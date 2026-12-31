import 'dart:io';

import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:zai_x/app/app_scroll_behavior.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/app/utils.dart';

class ImageViewer extends StatefulWidget {
  const ImageViewer({
    super.key,
    required this.initialIndex,
    required this.images,
  });

  final int initialIndex;
  final List<String> images;

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  late int _index = widget.initialIndex;
  late final _pages = PageController(initialPage: _index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialRegion(
    transparent: true,
    brightness: Brightness.dark,
    child: Scaffold(
      backgroundColor: Colors.black87,
      body: Stack(
        children: [
          ScrollConfiguration(
            behavior: const AppScrollBehavior(bounce: false),
            child: PhotoViewGallery.builder(
              itemCount: widget.images.length,
              pageController: _pages,
              onPageChanged: (i) => setState(() => _index = i),
              loadingBuilder: (_, _) => const Center(child: LoadingIndicator()),
              builder: (context, i) {
                final source = widget.images[i];
                return PhotoViewGalleryPageOptions(
                  filterQuality: FilterQuality.high,
                  imageProvider: source.startsWith('http')
                      ? ExtendedNetworkImageProvider(
                          source,
                          cache: true,
                          headers: const {
                            'Referer': 'http://www.zaimanhua.com/',
                          },
                        )
                      : FileImage(File(source)),
                  onTapUp: (_, _, _) => Navigator.of(context).pop(),
                );
              },
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      '${_index + 1}/${widget.images.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: FilledButton.tonalIcon(
                    onPressed: () => Utils.saveImage(widget.images[_index]),
                    icon: const Icon(Icons.save),
                    label: Text('保存'.i18n),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
