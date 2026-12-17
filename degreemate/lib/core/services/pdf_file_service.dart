import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../errors/app_exception.dart';

class PdfFileService {
  PdfFileService({this.baseDirProvider});

  final Future<Directory> Function()? baseDirProvider;

  Future<Directory> _getDownloadsDirectory() async {
    final base = baseDirProvider != null
        ? await baseDirProvider!()
        : await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'degreemate_pdfs'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<({String localPath, int fileSizeBytes})> saveOfflinePdf({
    required String fileKey,
    required String title,
    required String subtitle,
    required String bodyContent,
  }) async {
    try {
      String toAsciiSafe(String input) => input
          .replaceAll('•', '-')
          .replaceAll('–', '-')
          .replaceAll('—', '-')
          .replaceAll(RegExp(r'[^\x00-\x7F]'), ' ');

      final doc = pw.Document();
      final paragraphs = toAsciiSafe(bodyContent)
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      final safeTitle = toAsciiSafe(title);
      final safeSubtitle = toAsciiSafe(subtitle);

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#0D9488'),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DegreeMate - Study Materials Hub',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    safeTitle,
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    safeSubtitle,
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            for (final para in paragraphs) ...[
              pw.Text(
                para,
                style: const pw.TextStyle(fontSize: 12, lineSpacing: 4),
              ),
              pw.SizedBox(height: 10),
            ],
          ],
        ),
      );

      final bytes = await doc.save();
      final dir = await _getDownloadsDirectory();
      final safeName = fileKey.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File(p.join(dir.path, '$safeName.pdf'));
      await file.writeAsBytes(bytes, flush: true);
      return (localPath: file.path, fileSizeBytes: bytes.length);
    } catch (e) {
      throw StorageException('Failed to generate offline PDF file.', e);
    }
  }

  Future<void> deleteLocalPdf(String localPath) async {
    try {
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw StorageException('Failed to delete offline PDF file.', e);
    }
  }

  Future<bool> fileExists(String localPath) async {
    return File(localPath).exists();
  }
}

