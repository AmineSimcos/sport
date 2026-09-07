import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/utils/formatters.dart';
import '../models/member.dart';
import '../models/sale.dart';
import '../models/subscription.dart';
import 'settings_service.dart';

/// Generation des documents imprimables : carte adherent et ticket de caisse.
class PrintService {
  /// Carte adherent au format carte bancaire, QR code inclus.
  ///
  /// Le QR encode « IRONCORE:<code> » : le prefixe permet de distinguer une
  /// carte de la salle d'un code-barres produit lu par la meme douchette.
  Future<Uint8List> memberCard(Member member, {Subscription? sub}) async {
    final pw.Document doc = pw.Document();
    final String gym = SettingsService.to.gymName;
    final Uint8List? photo = _photoBytes(member);

    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(
          85.6 * PdfPageFormat.mm,
          54 * PdfPageFormat.mm,
          marginAll: 0,
        ),
        build: (pw.Context context) {
          return pw.Container(
            decoration: const pw.BoxDecoration(
              gradient: pw.LinearGradient(
                begin: pw.Alignment.topLeft,
                end: pw.Alignment.bottomRight,
                colors: <PdfColor>[
                  PdfColor.fromInt(0xFF141C26),
                  PdfColor.fromInt(0xFF2A1410),
                ],
              ),
            ),
            padding: const pw.EdgeInsets.all(14),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: <pw.Widget>[
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: <pw.Widget>[
                          pw.Text(
                            gym.toUpperCase(),
                            style: pw.TextStyle(
                              color: const PdfColor.fromInt(0xFFFF5A1F),
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 1.4,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'CARTE ADHERENT',
                            style: const pw.TextStyle(
                              color: PdfColor.fromInt(0xFF8C9BAD),
                              fontSize: 6,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: <pw.Widget>[
                          if (photo != null) ...<pw.Widget>[
                            pw.Container(
                              width: 34,
                              height: 34,
                              decoration: pw.BoxDecoration(
                                borderRadius: pw.BorderRadius.circular(6),
                                image: pw.DecorationImage(
                                  image: pw.MemoryImage(photo),
                                  fit: pw.BoxFit.cover,
                                ),
                              ),
                            ),
                            pw.SizedBox(width: 8),
                          ],
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: <pw.Widget>[
                                pw.Text(
                                  member.fullName,
                                  style: pw.TextStyle(
                                    color: PdfColors.white,
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.SizedBox(height: 1),
                                pw.Text(
                                  member.discipline ?? '',
                                  style: const pw.TextStyle(
                                    color: PdfColor.fromInt(0xFF8C9BAD),
                                    fontSize: 7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: <pw.Widget>[
                          pw.Text(
                            member.code,
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          if (sub != null)
                            pw.Text(
                              '${sub.planName} · valable jusqu\'au ${Fmt.date(sub.endDate)}',
                              style: const pw.TextStyle(
                                color: PdfColor.fromInt(0xFF8C9BAD),
                                fontSize: 6,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  width: 74,
                  height: 74,
                  padding: const pw.EdgeInsets.all(5),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: 'IRONCORE:${member.code}',
                    drawText: false,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    return doc.save();
  }

  /// Ticket de caisse au format rouleau 80 mm.
  Future<Uint8List> receipt(Sale sale) async {
    final pw.Document doc = pw.Document();
    final SettingsService s = SettingsService.to;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80.copyWith(
          marginLeft: 8,
          marginRight: 8,
          marginTop: 8,
          marginBottom: 8,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: <pw.Widget>[
              pw.Center(
                child: pw.Text(
                  s.gymName.toUpperCase(),
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                ),
              ),
              if (s.gymAddress.isNotEmpty)
                pw.Center(
                  child: pw.Text(s.gymAddress,
                      style: const pw.TextStyle(fontSize: 7)),
                ),
              if (s.gymPhone.isNotEmpty)
                pw.Center(
                  child: pw.Text('Tel. ${s.gymPhone}',
                      style: const pw.TextStyle(fontSize: 7)),
                ),
              pw.SizedBox(height: 8),
              pw.Divider(height: 1, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),
              _line('Ticket', sale.code),
              _line('Date', Fmt.dateTime(sale.createdAt)),
              if (sale.memberName != null) _line('Adherent', sale.memberName!),
              if (sale.staffName != null) _line('Caissier', sale.staffName!),
              pw.SizedBox(height: 4),
              pw.Divider(height: 1, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),
              ...sale.items.map(
                (SaleItem i) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: <pw.Widget>[
                      pw.Text(i.name, style: const pw.TextStyle(fontSize: 8)),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: <pw.Widget>[
                          pw.Text(
                            '${Fmt.number(i.quantity)} x ${Fmt.money(i.unitPrice)}',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                          pw.Text(
                            Fmt.money(i.total),
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Divider(height: 1, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),
              if (sale.discount > 0) _line('Remise', '- ${Fmt.money(sale.discount)}'),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: <pw.Widget>[
                  pw.Text('TOTAL',
                      style: pw.TextStyle(
                          fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text(Fmt.money(sale.total),
                      style: pw.TextStyle(
                          fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              _line('Regle par', sale.method.label),
              if (sale.paid > sale.total) ...<pw.Widget>[
                _line('Recu', Fmt.money(sale.paid)),
                _line('Rendu', Fmt.money(sale.change)),
              ],
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  s.receiptFooter,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  static pw.Widget _line(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 1.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(label, style: const pw.TextStyle(fontSize: 7.5)),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  Uint8List? _photoBytes(Member m) {
    final String? path = m.photoPath;
    if (path == null || path.isEmpty) return null;
    final File f = File(path);
    return f.existsSync() ? f.readAsBytesSync() : null;
  }

  /// Ouvre l'apercu avant impression du systeme.
  Future<void> preview(Uint8List bytes, {String name = 'document'}) async {
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat _) async => bytes,
      name: name,
    );
  }
}
