import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// One reference picture from `assets/reference/manifest.json`.
class ReferenceImage {
  const ReferenceImage(this.file, this.captionDe);
  final String file;
  final String captionDe;
}

/// Loads the manifest once. Missing manifest or keys simply mean "no images";
/// the app must work with zero pictures.
class ReferenceImages {
  ReferenceImages._(this._byKey);

  final Map<String, List<ReferenceImage>> _byKey;

  factory ReferenceImages.empty() => ReferenceImages._({});

  static Future<ReferenceImages> load(AssetBundle bundle) async {
    try {
      final json = jsonDecode(await bundle.loadString('assets/reference/manifest.json'))
          as Map<String, Object?>;
      return ReferenceImages._({
        for (final e in json.entries)
          if (!e.key.startsWith(r'$'))
            e.key: [
              for (final img in (e.value as List<Object?>).cast<Map<String, Object?>>())
                ReferenceImage(img['file'] as String, (img['caption_de'] as String?) ?? ''),
            ],
      });
    } on FlutterError {
      return ReferenceImages._({});
    }
  }

  List<ReferenceImage> forKey(String key) => _byKey[key] ?? const [];
}

/// Inherited access to the loaded manifest.
class ReferenceImagesScope extends InheritedWidget {
  const ReferenceImagesScope({super.key, required this.images, required super.child});
  final ReferenceImages images;

  static ReferenceImages of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReferenceImagesScope>()!.images;

  @override
  bool updateShouldNotify(ReferenceImagesScope oldWidget) => images != oldWidget.images;
}

/// A row of thumbnails for [imageKey]; renders nothing if there are none.
class ReferenceGallery extends StatelessWidget {
  const ReferenceGallery({super.key, required this.imageKey});
  final String imageKey;

  @override
  Widget build(BuildContext context) {
    final images = ReferenceImagesScope.of(context).forKey(imageKey);
    if (images.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: images.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final img = images[i];
            return InkWell(
              onTap: () => _open(context, img),
              child: SizedBox(
                width: 112,
                child: Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset('assets/reference/${img.file}',
                        height: 80, width: 112, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 4),
                  Text(img.captionDe,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }

  void _open(BuildContext context, ReferenceImage img) => showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: InteractiveViewer(child: Image.asset('assets/reference/${img.file}')),
            ),
            Padding(padding: const EdgeInsets.all(12), child: Text(img.captionDe)),
          ]),
        ),
      );
}
