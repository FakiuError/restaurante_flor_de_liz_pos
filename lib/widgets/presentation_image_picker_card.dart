import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class PresentationImagePickerCard extends StatelessWidget {
  final File? selectedFile;
  final String? selectedName;
  final String? selectedSize;
  final String currentImageUrl;
  final VoidCallback? onPick;
  final VoidCallback? onClearSelection;
  final Color brandColor;

  const PresentationImagePickerCard({
    super.key,
    required this.selectedFile,
    required this.selectedName,
    required this.selectedSize,
    required this.currentImageUrl,
    required this.onPick,
    required this.onClearSelection,
    required this.brandColor,
  });

  bool get _hasSelected => selectedFile != null;
  bool get _hasCurrent => currentImageUrl.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        final preview = ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: compact ? 112 : 92,
            height: compact ? 112 : 92,
            child: _buildPreview(),
          ),
        );
        final information = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _hasSelected
                  ? selectedName ?? 'Nueva imagen seleccionada'
                  : _hasCurrent
                      ? 'Imagen actual de la presentación'
                      : 'Imagen de la presentación',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 5),
            Text(
              _hasSelected
                  ? '${selectedSize ?? ''} · Se reemplazará la imagen actual al guardar.'
                  : _hasCurrent
                      ? 'Si seleccionas otra imagen, la anterior se eliminará del servidor al guardar.'
                      : 'Selecciona una sola imagen JPG, PNG o WEBP de máximo 25 MB.',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.35),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: onPick,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  ),
                  icon: Icon(
                    _hasSelected || _hasCurrent ? Icons.swap_horiz_rounded : Icons.image_outlined,
                    size: 18,
                  ),
                  label: Text(_hasSelected || _hasCurrent ? 'Cambiar imagen' : 'Seleccionar imagen'),
                ),
                if (_hasSelected)
                  OutlinedButton.icon(
                    onPressed: onClearSelection,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Cancelar selección'),
                  ),
              ],
            ),
          ],
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F8F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [preview, const SizedBox(height: 12), information],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    preview,
                    const SizedBox(width: 14),
                    Expanded(child: information),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildPreview() {
    if (_hasSelected) {
      return Image.file(
        selectedFile!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    if (_hasCurrent) {
      return CachedNetworkImage(
        imageUrl: currentImageUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: Colors.grey.shade200,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: Colors.white,
      child: Icon(Icons.image_outlined, color: brandColor, size: 34),
    );
  }
}
