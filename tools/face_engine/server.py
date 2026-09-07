"""Service local de vision pour IronCore : webcam + reconnaissance faciale.

IronCore s'adresse a ce service pour deux choses :

1. **La webcam.** Le greffon Flutter `camera_windows` n'arrive pas a ouvrir
   certaines webcams de portable (erreur MediaFoundation « l'objet specifie
   n'existe pas »), la ou OpenCV y parvient sans difficulte. Quand c'est le
   cas, l'application bascule sur ce service pour l'apercu et les captures.
2. **Les empreintes de visage**, calculees par InsightFace.

Le service n'ecoute que sur 127.0.0.1 : aucune image ne quitte le poste, et
rien n'est enregistre sur le disque.

Routes :

    GET  /health                    -> etat du service et de ses deux modules
    GET  /cameras                   -> webcams utilisables et leur resolution
    GET  /camera/frame?index=0      -> une image JPEG de la webcam
    POST /camera/close              -> libere la webcam
    POST /embed  {"image": "<b64>"} -> { "ok": true, "embedding": [...] }

Installation :

    python -m venv .venv
    .venv\\Scripts\\activate          (Windows)
    pip install -r requirements.txt

Lancement :

    python server.py                 (puis laisser la fenetre ouverte)

La reconnaissance faciale telecharge son modele (~300 Mo) au premier
demarrage. La partie webcam, elle, fonctionne immediatement : si InsightFace
n'est pas installe, le service demarre quand meme et sert la camera.
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import logging
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

import numpy as np
from PIL import Image

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s  %(levelname)-7s %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("ironcore.vision")

# Taille maximale acceptee pour une capture (garde-fou memoire).
MAX_IMAGE_BYTES = 12 * 1024 * 1024

# Nombre d'index de peripherique explores lors de la detection.
MAX_CAMERA_INDEX = 4

# Duree de validite du resultat de detection. Sonder un index demande
# d'ouvrir puis fermer le peripherique (~2 s chacun) : sans cache, chaque
# appel a /cameras bloquerait l'accueil plusieurs secondes.
DEVICE_CACHE_TTL = 120.0


class Camera:
    """Webcam partagee, lue en continu par un thread dedie.

    La lecture OpenCV tourne a ~30 images/s, mais la faire depuis la requete
    HTTP ajoute la latence du transport a celle de la capture : l'apercu
    tombait a une image par seconde. Le thread garde donc toujours une image
    JPEG prete, et la requete se contente de la renvoyer.

    La camera se libere toute seule apres quelques secondes sans demande :
    inutile de laisser la led allumee quand personne n'est devant la borne.
    """

    IDLE_TIMEOUT = 8.0  # secondes sans requete avant liberation

    def __init__(self, width: int = 1280, height: int = 720, quality: int = 80) -> None:
        self._lock = threading.Lock()
        self._latest: bytes | None = None
        self._latest_size: tuple[int, int] = (0, 0)
        # Luminance maximale de la derniere trame : une camera obturee ou
        # coupee par sa touche materielle continue de fournir un flux, mais
        # entierement noir. L'application doit pouvoir le dire a l'accueil.
        self._latest_max = 0
        self._index: int | None = None
        self._width = width
        self._height = height
        self._quality = quality
        self._thread: threading.Thread | None = None
        self._stop = threading.Event()
        self._last_request = 0.0
        self._error: str | None = None
        self._ready = threading.Event()
        self._devices_cache: list[dict] | None = None
        self._devices_cache_at = 0.0

    @staticmethod
    def _cv2():
        import cv2  # import tardif : le service demarre meme sans OpenCV

        return cv2

    # ── Detection ─────────────────────────────────────────────────────────

    def list_devices(self, force: bool = False) -> list[dict]:
        """Enumere les webcams du poste.

        Deux methodes, dans cet ordre :

        * DirectShow via pygrabber : instantane, et surtout il rend les vrais
          noms (« HP HD Camera » plutot que « Webcam 0 »).
        * A defaut, on sonde les index en ouvrant chaque peripherique. C'est
          lent (~2 s par index) et sans nom, d'ou la mise en cache.
        """
        if (
            not force
            and self._devices_cache is not None
            and time.time() - self._devices_cache_at < DEVICE_CACHE_TTL
        ):
            return self._devices_cache

        found = self._list_by_name() or self._list_by_probe()
        self._devices_cache = found
        self._devices_cache_at = time.time()
        return found

    @staticmethod
    def _list_by_name() -> list[dict]:
        """Noms DirectShow, sans ouvrir la moindre camera.

        L'enumeration tourne dans un sous-processus : DirectShow exige
        l'appartement COM du thread principal, et OpenCV a deja initialise
        COM autrement dans ce processus. Un processus neuf evite ce conflit,
        pour environ une seconde.
        """
        code = (
            "import json;"
            "from pygrabber.dshow_graph import FilterGraph;"
            "print(json.dumps(FilterGraph().get_input_devices()))"
        )
        try:
            done = subprocess.run(
                [sys.executable, "-c", code],
                capture_output=True,
                text=True,
                timeout=20,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            names = json.loads(done.stdout.strip().splitlines()[-1])
        except Exception as exc:  # noqa: BLE001 - dependance facultative
            log.debug("Enumeration par nom indisponible : %s", exc)
            return []
        return [
            {"index": i, "name": name, "width": 0, "height": 0}
            for i, name in enumerate(names)
        ]

    def _list_by_probe(self) -> list[dict]:
        """Repli sans pygrabber : on annonce les index usuels sans les ouvrir.

        Sonder reellement chaque index coute tres cher : une webcam virtuelle
        dont l'application telephone est fermee peut bloquer une trentaine de
        secondes. On laisse donc l'ouverture reelle trancher.
        """
        return [
            {"index": i, "name": f"Webcam {i}", "width": 0, "height": 0}
            for i in range(MAX_CAMERA_INDEX)
        ]

    # ── Flux ──────────────────────────────────────────────────────────────

    @property
    def latest_max(self) -> int:
        """Pixel le plus clair de la derniere trame (0 = image noire)."""
        return self._latest_max

    def grab_jpeg(self, index: int) -> bytes:
        """Derniere image JPEG de la webcam demandee."""
        self._last_request = time.time()
        if self._thread is None or not self._thread.is_alive() or self._index != index:
            self._start(index)
        # Le thread vient peut-etre de demarrer : on lui laisse le temps de
        # produire sa premiere image plutot que de repondre une erreur.
        if not self._ready.wait(timeout=6.0):
            raise RuntimeError(self._error or "aucune image recue de la webcam")
        with self._lock:
            if self._latest is None:
                raise RuntimeError(self._error or "aucune image disponible")
            return self._latest

    def _start(self, index: int) -> None:
        self.close()
        self._stop.clear()
        self._ready.clear()
        self._error = None
        self._index = index
        self._thread = threading.Thread(
            target=self._run, name=f"camera-{index}", daemon=True
        )
        self._thread.start()

    def _run(self) -> None:
        cv2 = self._cv2()
        index = self._index
        # DirectShow accepte des webcams que MediaFoundation refuse ; c'est
        # precisement le cas qui amene IronCore a utiliser ce service.
        cap = cv2.VideoCapture(index, cv2.CAP_DSHOW)
        if not cap.isOpened():
            cap.release()
            self._error = f"webcam {index} introuvable"
            self._ready.set()  # debloque les requetes en attente
            log.warning("Webcam %s introuvable.", index)
            return

        cap.set(cv2.CAP_PROP_FRAME_WIDTH, self._width)
        cap.set(cv2.CAP_PROP_FRAME_HEIGHT, self._height)
        cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
        log.info("Webcam %s ouverte.", index)

        vides = 0
        try:
            while not self._stop.is_set():
                ok, frame = cap.read()
                if not ok or frame is None:
                    vides += 1
                    if vides > 30:
                        self._error = "aucune image recue de la webcam"
                        self._ready.set()
                        break
                    time.sleep(0.03)
                    continue
                vides = 0
                ok, buffer = cv2.imencode(
                    ".jpg", frame, [int(cv2.IMWRITE_JPEG_QUALITY), self._quality]
                )
                if ok:
                    with self._lock:
                        self._latest = buffer.tobytes()
                        self._latest_size = (int(frame.shape[1]), int(frame.shape[0]))
                        self._latest_max = int(frame.max())
                    self._ready.set()

                if time.time() - self._last_request > self.IDLE_TIMEOUT:
                    log.info("Webcam %s liberee (inactivite).", index)
                    break
        finally:
            cap.release()
            with self._lock:
                self._latest = None
            self._index = None

    def close(self) -> None:
        self._stop.set()
        thread = self._thread
        if thread is not None and thread.is_alive():
            thread.join(timeout=3.0)
        self._thread = None
        self._index = None
        self._ready.clear()
        with self._lock:
            self._latest = None


class FaceEngine:
    """Enveloppe autour d'InsightFace.

    Le modele est charge une seule fois au demarrage : le premier appel a
    /embed doit rester aussi rapide que les suivants, sinon la borne d'accueil
    parait bloquee.
    """

    def __init__(self, model_name: str = "buffalo_l", det_size: int = 640) -> None:
        from insightface.app import FaceAnalysis  # import tardif : demarrage plus clair

        log.info("Chargement du modele %s...", model_name)
        self.app = FaceAnalysis(
            name=model_name,
            allowed_modules=["detection", "recognition"],
            providers=["CPUExecutionProvider"],
        )
        self.app.prepare(ctx_id=-1, det_size=(det_size, det_size))
        log.info("Modele pret.")

    def embed(self, image: Image.Image) -> tuple[list[float] | None, int]:
        """Retourne l'empreinte du plus grand visage detecte, et leur nombre.

        Quand plusieurs personnes sont dans le cadre, on retient le visage le
        plus grand : a l'entree d'une salle, c'est celui qui se presente.
        """
        rgb = np.asarray(image.convert("RGB"))
        bgr = rgb[:, :, ::-1]  # InsightFace attend du BGR
        faces = self.app.get(bgr)
        if not faces:
            return None, 0

        def area(face) -> float:
            x1, y1, x2, y2 = face.bbox
            return float((x2 - x1) * (y2 - y1))

        best = max(faces, key=area)
        vector = np.asarray(best.normed_embedding, dtype=np.float32)
        return vector.tolist(), len(faces)


class Handler(BaseHTTPRequestHandler):
    engine: FaceEngine | None = None
    camera: Camera | None = None
    protocol_version = "HTTP/1.1"
    # Sans cela, l'algorithme de Nagle ajoute plusieurs centaines de
    # millisecondes a chaque image : l'apercu de la borne devient saccade.
    disable_nagle_algorithm = True

    # ── Utilitaires de reponse ────────────────────────────────────────────

    def _send_json(self, status: int, payload: dict) -> None:
        self._send_bytes(status, "application/json; charset=utf-8",
                         json.dumps(payload).encode("utf-8"))

    def _send_bytes(
        self,
        status: int,
        content_type: str,
        body: bytes,
        extra: dict[str, str] | None = None,
    ) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for key, value in (extra or {}).items():
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(body)

    # ── Routes ────────────────────────────────────────────────────────────

    def do_GET(self) -> None:  # noqa: N802 (nom impose par la lib standard)
        route = urlparse(self.path)
        path = route.path.rstrip("/") or "/"

        if path in ("/health", "/"):
            self._send_json(200, {
                "ok": True,
                "service": "ironcore-vision",
                "recognition": Handler.engine is not None,
                "camera": Handler.camera is not None,
            })
            return

        if path == "/cameras":
            if Handler.camera is None:
                self._send_json(200, {"ok": False, "reason": "camera_disabled"})
                return
            force = parse_qs(route.query).get("refresh", ["0"])[0] == "1"
            try:
                self._send_json(
                    200,
                    {"ok": True, "cameras": Handler.camera.list_devices(force=force)},
                )
            except Exception as exc:  # noqa: BLE001
                log.warning("Enumeration des webcams impossible : %s", exc)
                self._send_json(200, {"ok": False, "reason": str(exc)})
            return

        if path == "/camera/frame":
            if Handler.camera is None:
                self._send_json(503, {"ok": False, "reason": "camera_disabled"})
                return
            params = parse_qs(route.query)
            try:
                index = int(params.get("index", ["0"])[0])
            except ValueError:
                index = 0
            try:
                body = Handler.camera.grab_jpeg(index)
                self._send_bytes(
                    200,
                    "image/jpeg",
                    body,
                    extra={"X-Frame-Max": str(Handler.camera.latest_max)},
                )
            except Exception as exc:  # noqa: BLE001
                log.warning("Capture impossible : %s", exc)
                self._send_json(503, {"ok": False, "reason": str(exc)})
            return

        self._send_json(404, {"ok": False, "reason": "not_found"})

    def do_POST(self) -> None:  # noqa: N802
        path = urlparse(self.path).path.rstrip("/") or "/"

        if path == "/camera/close":
            if Handler.camera is not None:
                Handler.camera.close()
            self._send_json(200, {"ok": True})
            return

        if path != "/embed":
            self._send_json(404, {"ok": False, "reason": "not_found"})
            return

        if Handler.engine is None:
            self._send_json(503, {"ok": False, "reason": "recognition_unavailable"})
            return

        length = int(self.headers.get("Content-Length", 0))
        if length <= 0 or length > MAX_IMAGE_BYTES:
            self._send_json(413, {"ok": False, "reason": "payload_too_large"})
            return

        try:
            payload = json.loads(self.rfile.read(length))
            raw = base64.b64decode(payload["image"])
            image = Image.open(io.BytesIO(raw))
        except Exception as exc:  # noqa: BLE001 - on renvoie l'erreur au client
            log.warning("Requete invalide : %s", exc)
            self._send_json(400, {"ok": False, "reason": "bad_request"})
            return

        try:
            embedding, count = Handler.engine.embed(image)
        except Exception as exc:  # noqa: BLE001
            log.exception("Echec du calcul d'empreinte")
            self._send_json(500, {"ok": False, "reason": str(exc)})
            return

        if embedding is None:
            self._send_json(200, {"ok": False, "reason": "no_face", "faces": 0})
            return

        self._send_json(200, {"ok": True, "embedding": embedding, "faces": count})

    def log_message(self, fmt: str, *args) -> None:
        log.debug(fmt, *args)


def main() -> None:
    parser = argparse.ArgumentParser(description="Service de vision IronCore")
    parser.add_argument("--host", default="127.0.0.1", help="interface d'ecoute")
    parser.add_argument("--port", type=int, default=8777, help="port d'ecoute")
    parser.add_argument("--model", default="buffalo_l", help="modele InsightFace")
    parser.add_argument("--no-camera", action="store_true",
                        help="ne pas servir la webcam")
    parser.add_argument("--no-recognition", action="store_true",
                        help="ne pas charger le modele de reconnaissance")
    args = parser.parse_args()

    if not args.no_camera:
        try:
            import cv2  # noqa: F401 - simple verification de disponibilite

            Handler.camera = Camera()
            log.info("Module webcam actif.")
        except ImportError:
            log.warning(
                "OpenCV absent : la webcam ne sera pas servie. "
                "Installez-le avec : pip install opencv-python"
            )

    if not args.no_recognition:
        try:
            Handler.engine = FaceEngine(model_name=args.model)
        except ImportError:
            log.warning(
                "InsightFace absent : la reconnaissance faciale est desactivee. "
                "Installez-la avec : pip install -r requirements.txt"
            )
        except Exception:  # noqa: BLE001
            log.exception("Chargement du modele impossible")

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    log.info("A l'ecoute sur http://%s:%s", args.host, args.port)
    log.info("Laissez cette fenetre ouverte pendant l'utilisation de la borne.")

    if Handler.camera is not None:
        # Detection immediate : la premiere requete de l'application trouve
        # ainsi la liste deja prete.
        try:
            devices = Handler.camera.list_devices()
            log.info("%d webcam(s) detectee(s).", len(devices))
            for d in devices:
                log.info("  index %s : %s", d["index"], d.get("name", "?"))
        except Exception as exc:  # noqa: BLE001
            log.warning("Detection initiale impossible : %s", exc)

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        log.info("Arret demande.")
    finally:
        if Handler.camera is not None:
            Handler.camera.close()
        server.server_close()


if __name__ == "__main__":
    main()
