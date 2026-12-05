import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Photo plein écran : pincer pour zoomer, double-toucher pour agrandir,
/// glisser vers le bas ou toucher ✕ pour fermer.
/// Fichier : lib/features/report_detail/photo_viewer_page.dart
///
/// Version finale. Cause du bug : le bouton ✕ (dans un SafeArea) n'était pas
/// « Positioned », donc le Stack prenait SA taille (une petite boîte en haut à
/// gauche) et la photo était dessinée dans cette boîte.
class PhotoViewerPage extends StatefulWidget {
  const PhotoViewerPage({super.key, required this.url});

  final String url;

  @override
  State<PhotoViewerPage> createState() => _PhotoViewerPageState();
}

class _PhotoViewerPageState extends State<PhotoViewerPage> {
  final TransformationController _controller = TransformationController();
  Offset? _doubleTapAt;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _zoomed => _controller.value.getMaxScaleOnAxis() > 1.05;

  void _toggleZoom() {
    if (_zoomed || _doubleTapAt == null) {
      _controller.value = Matrix4.identity();
    } else {
      final p = _doubleTapAt!;
      _controller.value = Matrix4.identity()
        ..translate(-p.dx * 1.5, -p.dy * 1.5)
        ..scale(2.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _controller,
                minScale: 1,
                maxScale: 5,
                // Glisser vers le bas (sans être zoomé) ferme la photo.
                onInteractionEnd: (d) {
                  if (!_zoomed && d.velocity.pixelsPerSecond.dy > 900) {
                    Navigator.of(context).maybePop();
                  }
                },
                child: SizedBox.expand(
                  child: Image.network(
                    widget.url,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) => progress == null
                        ? child
                        : const Center(child: CircularProgressIndicator(color: Colors.white54)),
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Symbols.broken_image_rounded, color: Colors.white54, size: 64),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Positioned : sinon le Stack se réduit à la taille de ce bouton.
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  tooltip: 'Fermer',
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(Symbols.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
