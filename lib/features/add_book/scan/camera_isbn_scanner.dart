import 'dart:async';

import 'package:book_shelved/core/design_system/platform/haptics.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_spacing.dart';
import 'package:book_shelved/core/design_system/tokens/app_typography.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/scan/isbn_barcode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

typedef IsbnScannerBuilder = Widget Function(
  ValueChanged<String> onIsbn,
  VoidCallback onTypeInstead,
);

Widget cameraIsbnScanner(
  ValueChanged<String> onIsbn,
  VoidCallback onTypeInstead,
) => CameraIsbnScanner(onIsbn: onIsbn, onTypeInstead: onTypeInstead);

class CameraIsbnScanner extends StatefulWidget {
  const new({required this.onIsbn, required this.onTypeInstead, super.key});

  final ValueChanged<String> onIsbn;
  final VoidCallback onTypeInstead;

  @override
  State<CameraIsbnScanner> createState() => _CameraIsbnScannerState();
}

class _CameraIsbnScannerState extends State<CameraIsbnScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  String? _lastIsbn;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _detected(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final isbn = isbnFromBarcode(barcode.rawValue);
      if (isbn == null || isbn == _lastIsbn) continue;
      _lastIsbn = isbn;
      unawaited(Haptics.of(context).light());
      widget.onIsbn(isbn);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _detected,
      errorBuilder: (context, error) => ScannerProblem(
        permissionDenied:
            error.errorCode == MobileScannerErrorCode.permissionDenied,
        onTypeInstead: widget.onTypeInstead,
      ),
    );
  }
}

class ScannerProblem extends StatelessWidget {
  const new({
    required this.permissionDenied,
    required this.onTypeInstead,
    super.key,
  });

  final bool permissionDenied;
  final VoidCallback onTypeInstead;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    return ColoredBox(
      color: colors.bgSurface,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: spacing.md,
            children: [
              Icon(Icons.no_photography_outlined, color: colors.textSecondary),
              Text(
                permissionDenied
                    ? l10n.addBookScanCameraDenied
                    : l10n.addBookScanUnavailable,
                textAlign: TextAlign.center,
                style: AppTypography.of(context).body
                    .copyWith(color: colors.textPrimary),
              ),
              FilledButton(
                onPressed: onTypeInstead,
                child: Text(l10n.addBookTypeInstead),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
