import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/domain/models/person.model.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/models/search/search_filter.model.dart';
import 'package:picstouch_mobile/providers/search/paginated_search.provider.dart';
import 'package:picstouch_mobile/providers/search/search_input_focus.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';
import 'package:picstouch_mobile/widgets/asset_grid/multiselect_grid.dart';
import 'package:picstouch_mobile/widgets/common/search_field.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/camera_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/display_option_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/filter_bottom_sheet_scaffold.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/location_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/media_type_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/people_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/search_filter_chip.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/search_filter_utils.dart';

@RoutePage()
class SearchPage extends HookConsumerWidget {
  const SearchPage({super.key, this.prefilter});

  final SearchFilter? prefilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSearchType = useState<TextSearchType>(TextSearchType.description);
    final searchHintText = useState<String>('무엇이든 찾아보세요');
    final textSearchController = useTextEditingController();
    useListenable(textSearchController);
    final filter = useState<SearchFilter>(
      SearchFilter(
        people: prefilter?.people ?? {},
        location: prefilter?.location ?? SearchLocationFilter(),
        camera: prefilter?.camera ?? SearchCameraFilter(),
        date: prefilter?.date ?? SearchDateFilter(),
        display: prefilter?.display ?? SearchDisplayFilters(isNotInAlbum: false, isArchive: false, isFavorite: false),
        mediaType: prefilter?.mediaType ?? AssetType.other,
        language: "${context.locale.languageCode}-${context.locale.countryCode}",
      ),
    );

    final previousFilter = useState<SearchFilter?>(null);

    final peopleCurrentFilterWidget = useState<Widget?>(null);
    final dateRangeCurrentFilterWidget = useState<Widget?>(null);
    final cameraCurrentFilterWidget = useState<Widget?>(null);
    final locationCurrentFilterWidget = useState<Widget?>(null);
    final mediaTypeCurrentFilterWidget = useState<Widget?>(null);
    final displayOptionCurrentFilterWidget = useState<Widget?>(null);

    final isSearching = useState(false);
    final searchResult = ref.watch(paginatedSearchProvider);
    final hasResults = searchResult.assets.isNotEmpty;

    SnackBar searchInfoSnackBar(String message) {
      return SnackBar(
        content: Text(message, style: context.textTheme.labelLarge),
        showCloseIcon: true,
        behavior: SnackBarBehavior.fixed,
        closeIconColor: context.colorScheme.onSurface,
      );
    }

    search() async {
      if (filter.value.isEmpty) {
        return;
      }

      if (prefilter == null && filter.value == previousFilter.value) {
        return;
      }

      isSearching.value = true;
      ref.watch(paginatedSearchProvider.notifier).clear();
      final hasResult = await ref.watch(paginatedSearchProvider.notifier).search(filter.value);

      if (!hasResult) {
        context.showSnackBar(searchInfoSnackBar('search_no_result'.tr()));
      }

      previousFilter.value = filter.value;
      isSearching.value = false;
    }

    loadMoreSearchResult() async {
      isSearching.value = true;
      final hasResult = await ref.watch(paginatedSearchProvider.notifier).search(filter.value);

      if (!hasResult) {
        context.showSnackBar(searchInfoSnackBar('search_no_more_result'.tr()));
      }

      isSearching.value = false;
    }

    searchPrefilter() {
      if (prefilter != null) {
        Future.delayed(Duration.zero, () {
          search();

          if (prefilter!.location.city != null) {
            locationCurrentFilterWidget.value = Text(prefilter!.location.city!, style: context.textTheme.labelLarge);
          }
        });
      }
    }

    useEffect(() {
      Future.microtask(() => ref.invalidate(paginatedSearchProvider));
      searchPrefilter();

      return null;
    }, []);

    showPeoplePicker() {
      handleOnSelect(Set<PersonDto> value) {
        filter.value = filter.value.copyWith(people: value);

        peopleCurrentFilterWidget.value = Text(
          value.map((e) => e.name != '' ? e.name : 'no_name'.tr()).join(', '),
          style: context.textTheme.labelLarge,
        );
      }

      handleClear() {
        filter.value = filter.value.copyWith(people: {});

        peopleCurrentFilterWidget.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        child: FractionallySizedBox(
          heightFactor: 0.8,
          child: FilterBottomSheetScaffold(
            title: 'search_filter_people_title'.tr(),
            expanded: true,
            onSearch: search,
            onClear: handleClear,
            child: PeoplePicker(onSelect: handleOnSelect, filter: filter.value.people),
          ),
        ),
      );
    }

    showLocationPicker() {
      handleOnSelect(Map<String, String?> value) {
        filter.value = filter.value.copyWith(
          location: SearchLocationFilter(country: value['country'], city: value['city'], state: value['state']),
        );

        final locationText = <String>[];
        if (value['country'] != null) {
          locationText.add(value['country']!);
        }

        if (value['state'] != null) {
          locationText.add(value['state']!);
        }

        if (value['city'] != null) {
          locationText.add(value['city']!);
        }

        locationCurrentFilterWidget.value = Text(locationText.join(', '), style: context.textTheme.labelLarge);
      }

      handleClear() {
        filter.value = filter.value.copyWith(location: SearchLocationFilter());

        locationCurrentFilterWidget.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_location_title'.tr(),
          onSearch: search,
          onClear: handleClear,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Container(
              padding: EdgeInsets.only(bottom: context.viewInsets.bottom),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: LocationPicker(onSelected: handleOnSelect, filter: filter.value.location),
              ),
            ),
          ),
        ),
      );
    }

    showCameraPicker() {
      handleOnSelect(Map<String, String?> value) {
        filter.value = filter.value.copyWith(
          camera: SearchCameraFilter(make: value['make'], model: value['model']),
        );

        cameraCurrentFilterWidget.value = Text(
          '${value['make'] ?? ''} ${value['model'] ?? ''}',
          style: context.textTheme.labelLarge,
        );
      }

      handleClear() {
        filter.value = filter.value.copyWith(camera: SearchCameraFilter());

        cameraCurrentFilterWidget.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_camera_title'.tr(),
          onSearch: search,
          onClear: handleClear,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: CameraPicker(onSelect: handleOnSelect, filter: filter.value.camera),
          ),
        ),
      );
    }

    showDatePicker() async {
      final firstDate = DateTime(1900);
      final lastDate = DateTime.now();

      final date = await showDateRangePicker(
        context: context,
        firstDate: firstDate,
        lastDate: lastDate,
        currentDate: DateTime.now(),
        initialDateRange: DateTimeRange(
          start: filter.value.date.takenAfter ?? lastDate,
          end: filter.value.date.takenBefore ?? lastDate,
        ),
        helpText: 'search_filter_date_title'.tr(),
        cancelText: 'cancel'.tr(),
        confirmText: 'select'.tr(),
        saveText: 'save'.tr(),
        errorFormatText: 'invalid_date_format'.tr(),
        errorInvalidText: 'invalid_date'.tr(),
        fieldStartHintText: 'start_date'.tr(),
        fieldEndHintText: 'end_date'.tr(),
        initialEntryMode: DatePickerEntryMode.calendar,
        keyboardType: TextInputType.text,
      );

      if (date == null) {
        filter.value = filter.value.copyWith(date: SearchDateFilter());

        dateRangeCurrentFilterWidget.value = null;
        search();
        return;
      }

      filter.value = filter.value.copyWith(
        date: SearchDateFilter(
          takenAfter: date.start,
          takenBefore: date.end.add(const Duration(hours: 23, minutes: 59, seconds: 59)),
        ),
      );

      // If date range is less than 24 hours, set the end date to the end of the day
      if (date.end.difference(date.start).inHours < 24) {
        dateRangeCurrentFilterWidget.value = Text(
          DateFormat.yMMMd().format(date.start.toLocal()),
          style: context.textTheme.labelLarge,
        );
      } else {
        dateRangeCurrentFilterWidget.value = Text(
          'search_filter_date_interval'.tr(
            namedArgs: {
              "start": DateFormat.yMMMd().format(date.start.toLocal()),
              "end": DateFormat.yMMMd().format(date.end.toLocal()),
            },
          ),
          style: context.textTheme.labelLarge,
        );
      }

      search();
    }

    // MEDIA PICKER
    showMediaTypePicker() {
      handleOnSelected(AssetType assetType) {
        filter.value = filter.value.copyWith(mediaType: assetType);

        mediaTypeCurrentFilterWidget.value = Text(
          assetType == AssetType.image
              ? 'image'.tr()
              : assetType == AssetType.video
              ? 'video'.tr()
              : 'all'.tr(),
          style: context.textTheme.labelLarge,
        );
      }

      handleClear() {
        filter.value = filter.value.copyWith(mediaType: AssetType.other);

        mediaTypeCurrentFilterWidget.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_media_type_title'.tr(),
          onSearch: search,
          onClear: handleClear,
          child: MediaTypePicker(onSelect: handleOnSelected, filter: filter.value.mediaType),
        ),
      );
    }

    // DISPLAY OPTION
    showDisplayOptionPicker() {
      handleOnSelect(Map<DisplayOption, bool> value) {
        final filterText = <String>[];
        value.forEach((key, value) {
          switch (key) {
            case DisplayOption.notInAlbum:
              filter.value = filter.value.copyWith(display: filter.value.display.copyWith(isNotInAlbum: value));
              if (value) {
                filterText.add('search_filter_display_option_not_in_album'.tr());
              }
              break;
            case DisplayOption.archive:
              filter.value = filter.value.copyWith(display: filter.value.display.copyWith(isArchive: value));
              if (value) {
                filterText.add('archive'.tr());
              }
              break;
            case DisplayOption.favorite:
              filter.value = filter.value.copyWith(display: filter.value.display.copyWith(isFavorite: value));
              if (value) {
                filterText.add('favorite'.tr());
              }
              break;
          }
        });

        if (filterText.isEmpty) {
          displayOptionCurrentFilterWidget.value = null;
          return;
        }

        displayOptionCurrentFilterWidget.value = Text(filterText.join(', '), style: context.textTheme.labelLarge);
      }

      handleClear() {
        filter.value = filter.value.copyWith(
          display: SearchDisplayFilters(isNotInAlbum: false, isArchive: false, isFavorite: false),
        );

        displayOptionCurrentFilterWidget.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        child: FilterBottomSheetScaffold(
          title: 'display_options'.tr(),
          onSearch: search,
          onClear: handleClear,
          child: DisplayOptionPicker(onSelect: handleOnSelect, filter: filter.value.display),
        ),
      );
    }

    handleTextSubmitted(String value) {
      switch (textSearchType.value) {
        case TextSearchType.filename:
          filter.value = filter.value.copyWith(filename: value, context: '', description: '');

          break;
        case TextSearchType.context:
        case TextSearchType.description:
          filter.value = filter.value.copyWith(filename: '', context: '', description: value);
          break;
      }

      search();
    }

    IconData getSearchPrefixIcon() => switch (textSearchType.value) {
      TextSearchType.filename => Icons.abc_rounded,
      TextSearchType.context => Icons.text_snippet_outlined,
      TextSearchType.description => Icons.text_snippet_outlined,
    };

    void selectSearchType(TextSearchType type) {
      textSearchType.value = type;
      searchHintText.value = switch (type) {
        TextSearchType.filename => '파일명이나 확장자를 입력하세요',
        _ => '무엇이든 찾아보세요',
      };
    }

    void applyQuickFilter(SearchFilter Function(SearchFilter) updateFilter) {
      final resetFilter = filter.value.copyWith(
        filename: '',
        context: '',
        description: '',
        people: {},
        location: SearchLocationFilter(),
        camera: SearchCameraFilter(),
        date: SearchDateFilter(),
        display: SearchDisplayFilters(isNotInAlbum: false, isArchive: false, isFavorite: false),
        mediaType: AssetType.other,
      );
      filter.value = updateFilter(resetFilter);
      textSearchController.clear();
      previousFilter.value = null;
      search();
    }

    void useSuggestion(String text) {
      textSearchController.text = text;
      selectSearchType(TextSearchType.description);
      handleTextSubmitted(text);
    }

    Widget searchTypeSelector() {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Wrap(
          spacing: 12,
          children: [
            ChoiceChip(
              label: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  'search_filter_filename'.tr(),
                  style: getTextStyle(
                    14,
                    FontWeight.w600,
                    color: textSearchType.value == TextSearchType.filename
                        ? PicstouchPalette.primary
                        : PicstouchPalette.textMuted,
                  ),
                ),
              ),
              selected: textSearchType.value == TextSearchType.filename,
              onSelected: (_) => selectSearchType(TextSearchType.filename),
              backgroundColor: Colors.white,
              selectedColor: PicstouchPalette.primary.withOpacity(0.12),
              shape: StadiumBorder(
                side: BorderSide(
                  color: textSearchType.value == TextSearchType.filename
                      ? PicstouchPalette.primary
                      : PicstouchPalette.border,
                ),
              ),
            ),
            ChoiceChip(
              label: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  'search_by_description'.tr(),
                  style: getTextStyle(
                    14,
                    FontWeight.w600,
                    color: textSearchType.value == TextSearchType.description
                        ? PicstouchPalette.primary
                        : PicstouchPalette.textMuted,
                  ),
                ),
              ),
              selected: textSearchType.value != TextSearchType.filename,
              onSelected: (_) => selectSearchType(TextSearchType.description),
              backgroundColor: Colors.white,
              selectedColor: PicstouchPalette.primary.withOpacity(0.12),
              shape: StadiumBorder(
                side: BorderSide(
                  color: textSearchType.value != TextSearchType.filename
                      ? PicstouchPalette.primary
                      : PicstouchPalette.border,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final categoryChips = [
      _CategoryChipData(
        label: '사진',
        icon: Icons.photo_outlined,
        onTap: () => applyQuickFilter((current) => current.copyWith(mediaType: AssetType.image)),
      ),
      _CategoryChipData(
        label: '동영상',
        icon: Icons.videocam_outlined,
        onTap: () => applyQuickFilter((current) => current.copyWith(mediaType: AssetType.video)),
      ),
      _CategoryChipData(
        label: '즐겨찾기',
        icon: Icons.favorite_border_rounded,
        onTap: () =>
            applyQuickFilter((current) => current.copyWith(display: current.display.copyWith(isFavorite: true))),
      ),
      _CategoryChipData(
        label: '앨범 미포함',
        icon: Icons.photo_library_outlined,
        onTap: () =>
            applyQuickFilter((current) => current.copyWith(display: current.display.copyWith(isNotInAlbum: true))),
      ),
      _CategoryChipData(
        label: '아카이브',
        icon: Icons.archive_outlined,
        onTap: () =>
            applyQuickFilter((current) => current.copyWith(display: current.display.copyWith(isArchive: true))),
      ),
      _CategoryChipData(
        label: '최근 촬영',
        icon: Icons.flash_on_rounded,
        onTap: () => applyQuickFilter((current) {
          final now = DateTime.now();
          final lastMonth = now.subtract(const Duration(days: 30));
          return current.copyWith(
            date: SearchDateFilter(takenAfter: lastMonth, takenBefore: now),
          );
        }),
      ),
      _CategoryChipData(label: '사람', icon: Icons.people_alt_outlined, onTap: showPeoplePicker),
      _CategoryChipData(label: '위치', icon: Icons.location_on_outlined, onTap: showLocationPicker),
      _CategoryChipData(label: '카메라', icon: Icons.camera_alt_outlined, onTap: showCameraPicker),
      _CategoryChipData(label: '날짜', icon: Icons.date_range_outlined, onTap: showDatePicker),
    ];

    final topSuggestions = ['가족 여행 사진 보여줘', '작년 여름 바다 사진', '반려동물 웃는 사진', '야경 사진 모아줘', '드론으로 찍은 풍경', '주말에 찍은 영상'];

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PicstouchPalette.border.withOpacity(0.7)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 6)),
                  ],
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.search_rounded, color: Color(0xFFB6BAC6), size: 20),
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2), // 바깥 패딩(필드 주변)
                        decoration: BoxDecoration(
                          color: Colors.transparent, // 배경색
                        ),
                        child: TextField(
                          controller: textSearchController,
                          focusNode: ref.watch(searchInputFocusProvider),
                          onSubmitted: handleTextSubmitted,
                          style: getTextStyle(15, FontWeight.w500, color: PicstouchPalette.textPrimary),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 14), // "안쪽" 패딩(텍스트 영역)
                          ),
                        ),
                      ),
                    ),
                    if (textSearchController.text.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: PicstouchPalette.textMuted, size: 18),
                        onPressed: () {
                          textSearchController.clear();
                          filter.value = filter.value.copyWith(filename: '', description: '', context: '');
                          previousFilter.value = null;
                        },
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('검색 방식', style: getTextStyle(13, FontWeight.w700, color: PicstouchPalette.textPrimary)),
            ),
            searchTypeSelector(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: isSearching.value
                    ? const Center(child: CircularProgressIndicator())
                    : hasResults
                    ? SearchResultGrid(onScrollEnd: loadMoreSearchResult)
                    : DefaultSearchContent(
                        categories: categoryChips,
                        suggestions: topSuggestions,
                        onSuggestionTap: useSuggestion,
                        onCategoryTap: (chip) => chip.onTap(),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchResultGrid extends StatelessWidget {
  final VoidCallback onScrollEnd;

  const SearchResultGrid({super.key, required this.onScrollEnd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Container(
        decoration: PicstouchPalette.softSurface(radius: 24, color: Colors.white, borderOpacity: 0.12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: NotificationListener<ScrollEndNotification>(
            onNotification: (notification) {
              final isBottomSheetNotification =
                  notification.context?.findAncestorWidgetOfExactType<DraggableScrollableSheet>() != null;

              final metrics = notification.metrics;
              final isVerticalScroll = metrics.axis == Axis.vertical;

              if (metrics.pixels >= metrics.maxScrollExtent && isVerticalScroll && !isBottomSheetNotification) {
                onScrollEnd();
              }

              return true;
            },
            child: MultiselectGrid(
              renderListProvider: paginatedSearchRenderListProvider,
              archiveEnabled: true,
              deleteEnabled: true,
              editEnabled: true,
              favoriteEnabled: true,
              stackEnabled: false,
              dragScrollLabelEnabled: false,
              emptyIndicator: const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

class DefaultSearchContent extends StatelessWidget {
  const DefaultSearchContent({
    super.key,
    required this.categories,
    required this.suggestions,
    required this.onSuggestionTap,
    required this.onCategoryTap,
  });

  final List<_CategoryChipData> categories;
  final List<String> suggestions;
  final void Function(String) onSuggestionTap;
  final void Function(_CategoryChipData) onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('카테고리', style: getTextStyle(13, FontWeight.w700, color: PicstouchPalette.textMuted)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: categories.map((chip) => _CategoryChip(data: chip, onTap: () => onCategoryTap(chip))).toList(),
          ),
          const SizedBox(height: 24),
          Text('질문 TOP', style: getTextStyle(13, FontWeight.w700, color: PicstouchPalette.textMuted)),
          const SizedBox(height: 12),
          ...suggestions
              .map(
                (text) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SuggestionTile(text: text, onTap: () => onSuggestionTap(text)),
                ),
              )
              .toList(),
        ],
      ),
    );
  }
}

class _CategoryChipData {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  _CategoryChipData({required this.label, required this.icon, required this.onTap});
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.data, required this.onTap});

  final _CategoryChipData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F5F8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PicstouchPalette.border.withOpacity(0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(data.icon, size: 16, color: PicstouchPalette.textMuted),
            const SizedBox(width: 6),
            Text(data.label, style: getTextStyle(13, FontWeight.w600, color: PicstouchPalette.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(color: const Color(0xFFE8ECF1), borderRadius: BorderRadius.circular(6)),
              child: Center(
                child: Text('Q', style: getTextStyle(12, FontWeight.w700, color: PicstouchPalette.textMuted)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: getTextStyle(14, FontWeight.w600, color: PicstouchPalette.textSecondary)),
            ),
            Icon(Icons.chevron_right_rounded, color: PicstouchPalette.textMuted.withOpacity(0.8), size: 18),
          ],
        ),
      ),
    );
  }
}
