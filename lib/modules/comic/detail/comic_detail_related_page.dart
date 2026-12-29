import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/material_region.dart';
import 'package:zai_x/modules/bookshelf/shelf_book_card.dart';
import 'package:zai_x/app/app_style.dart';
import 'package:zai_x/models/comic/comic_related_model.dart';
import 'package:zai_x/routes/app_navigator.dart';
import 'package:zai_x/widgets/net_image.dart';
import 'package:zai_x/app/i18n.dart';

class ComicDetailRelatedPage extends StatelessWidget {
  final ComicRelatedModel related;
  const ComicDetailRelatedPage(this.related, {super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialRegion(
        transparent: true,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              ListTile(
                title: Text("作品相关".i18n,
                    style: Theme.of(context).textTheme.titleLarge),
                trailing: IconButton(
                  onPressed: () {
                    AppNavigator.closePage();
                  },
                  icon: const Icon(Icons.close),
                ),
                contentPadding: AppStyle.edgeInsetsL12,
              ),
              const Divider(
                height: 1,
              ),
              Expanded(
                child: ListView(
                  padding: AppStyle.edgeInsetsA12.copyWith(top: 0),
                  children: [
                    ...related.authorComics.map(
                      (e) => buildCard(
                          context, "${e.authorName}的其他作品".i18n, e.data,
                          onTap: () {
                        AppNavigator.toComicAuthorDetail(e.authorId);
                      }),
                    ),
                    buildCard(context, "同类题材作品".i18n, related.themeComics),
                    buildCard(context, "轻小说".i18n, related.novels,
                        isComic: false),
                  ],
                ),
              ),
            ],
          ),
        ));
  }

  Widget buildCard(
      BuildContext context, String title, List<ComicRelatedItemModel> list,
      {Function()? onTap, bool isComic = true}) {
    return Visibility(
      visible: list.isNotEmpty,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
              padding: AppStyle.edgeInsetsV8,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Visibility(
                    visible: onTap != null,
                    child: IconButton(
                      onPressed: onTap,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ),
                ],
              )),
          LayoutBuilder(builder: (ctx, constraints) {
            final count = ((constraints.maxWidth + 12) ~/ 132).clamp(2, 8);
            final width = (constraints.maxWidth + 12) / count - 12;
            return Wrap(spacing: 12, runSpacing: 16, children: [
              for (final item in list)
                SizedBox(
                    width: width,
                    child: ShelfBookCard(
                        cover: NetImage(item.cover, thumbnail: true),
                        title: item.name.i18n,
                        chapter: item.status.i18n,
                        onTap: () {
                          if (isComic) {
                            AppNavigator.toComicDetail(item.id);
                          } else {
                            AppNavigator.toNovelDetail(item.id);
                          }
                        })),
            ]);
          })
        ],
      ),
    );
  }
}
