import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/enums.dart';
import 'package:picstouch_mobile/domain/models/person.model.dart';
import 'package:picstouch_mobile/domain/models/timeline.model.dart';
import 'package:picstouch_mobile/entities/asset.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:intl/intl.dart';
import 'package:picstouch_mobile/models/search/search_filter.model.dart';
import 'package:picstouch_mobile/presentation/pages/search/paginated_search.provider.dart';
import 'package:picstouch_mobile/presentation/widgets/bottom_sheet/general_bottom_sheet.widget.dart';
import 'package:picstouch_mobile/presentation/widgets/timeline/timeline.widget.dart';
import 'package:picstouch_mobile/providers/infrastructure/timeline.provider.dart';
import 'package:picstouch_mobile/providers/search/search_input_focus.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/camera_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/display_option_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/filter_bottom_sheet_scaffold.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/location_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/media_type_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/people_picker.dart';
import 'package:picstouch_mobile/widgets/search/search_filter/search_filter_utils.dart';

import '../../../theme/picstouch_palette.dart';
import '../../../theme/text_styles.dart';

@RoutePage()
class DriftSearchPage extends HookConsumerWidget {
  const DriftSearchPage({super.key, this.preFilter});

  final SearchFilter? preFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSearchType = useState<TextSearchType>(TextSearchType.description);
    final searchHintText = useState<String>('촬영 날짜, 장소, 설명으로 검색하세요');
    final textSearchController = useTextEditingController();
    useListenable(textSearchController);
    final filter = useState<SearchFilter>(
      SearchFilter(
        people: preFilter?.people ?? {},
        location: preFilter?.location ?? SearchLocationFilter(),
        camera: preFilter?.camera ?? SearchCameraFilter(),
        date: preFilter?.date ?? SearchDateFilter(),
        display: preFilter?.display ?? SearchDisplayFilters(isNotInAlbum: false, isArchive: false, isFavorite: false),
        mediaType: preFilter?.mediaType ?? AssetType.other,
        language: "${context.locale.languageCode}-${context.locale.countryCode}",
      ),
    );

    final previousFilter = useState<SearchFilter?>(null);

    final peopleCurrentFilterText = useState<String?>(null);
    final dateRangeCurrentFilterText = useState<String?>(null);
    final cameraCurrentFilterText = useState<String?>(null);
    final locationCurrentFilterText = useState<String?>(null);
    final mediaTypeCurrentFilterText = useState<String?>(null);
    final displayOptionCurrentFilterText = useState<String?>(null);

    final isSearching = useState(false);
    final searchResult = ref.watch(paginatedSearchProvider);
    final hasResults = searchResult.totalAssets > 0;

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

      if (preFilter == null && filter.value == previousFilter.value) {
        return;
      }

      isSearching.value = true;
      ref.watch(paginatedSearchProvider.notifier).clear();
      final hasResult = await ref.watch(paginatedSearchProvider.notifier).search(filter.value);

      if (!hasResult) {
        context.showSnackBar(searchInfoSnackBar('search_no_result'.t(context: context)));
      }

      previousFilter.value = filter.value;
      isSearching.value = false;
    }

    loadMoreSearchResult() async {
      isSearching.value = true;
      final hasResult = await ref.watch(paginatedSearchProvider.notifier).search(filter.value);

      if (!hasResult) {
        context.showSnackBar(searchInfoSnackBar('search_no_more_result'.t(context: context)));
      }

      isSearching.value = false;
    }

    searchPreFilter() {
      if (preFilter != null) {
        Future.delayed(Duration.zero, () {
          search();

          if (preFilter!.location.city != null) {
            locationCurrentFilterText.value = preFilter!.location.city;
          }
        });
      }
    }

    useEffect(() {
      Future.microtask(() => ref.invalidate(paginatedSearchProvider));
      searchPreFilter();

      return null;
    }, []);

    showPeoplePicker() {
      handleOnSelect(Set<PersonDto> value) {
        filter.value = filter.value.copyWith(people: value);
        peopleCurrentFilterText.value = value
            .map((e) => e.name.isNotEmpty ? e.name : 'no_name'.t(context: context))
            .join(', ');
      }

      handleClear() {
        filter.value = filter.value.copyWith(people: {});
        peopleCurrentFilterText.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        child: FractionallySizedBox(
          heightFactor: 0.8,
          child: FilterBottomSheetScaffold(
            title: 'search_filter_people_title'.t(context: context),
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

        locationCurrentFilterText.value = locationText.isEmpty ? null : locationText.join(', ');
      }

      handleClear() {
        filter.value = filter.value.copyWith(location: SearchLocationFilter());

        locationCurrentFilterText.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_location_title'.t(context: context),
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

        final text = [value['make'], value['model']].where((part) => part != null && part!.isNotEmpty).join(' ');
        cameraCurrentFilterText.value = text.isEmpty ? null : text;
      }

      handleClear() {
        filter.value = filter.value.copyWith(camera: SearchCameraFilter());

        cameraCurrentFilterText.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_camera_title'.t(context: context),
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
        helpText: 'search_filter_date_title'.t(context: context),
        cancelText: 'cancel'.t(context: context),
        confirmText: 'select'.t(context: context),
        saveText: 'save'.t(context: context),
        errorFormatText: 'invalid_date_format'.t(context: context),
        errorInvalidText: 'invalid_date'.t(context: context),
        fieldStartHintText: 'start_date'.t(context: context),
        fieldEndHintText: 'end_date'.t(context: context),
        initialEntryMode: DatePickerEntryMode.calendar,
        keyboardType: TextInputType.text,
      );

      if (date == null) {
        filter.value = filter.value.copyWith(date: SearchDateFilter());

        dateRangeCurrentFilterText.value = null;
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
        dateRangeCurrentFilterText.value = DateFormat.yMMMd().format(date.start.toLocal());
      } else {
        dateRangeCurrentFilterText.value = 'search_filter_date_interval'.t(
          context: context,
          args: {
            "start": DateFormat.yMMMd().format(date.start.toLocal()),
            "end": DateFormat.yMMMd().format(date.end.toLocal()),
          },
        );
      }

      search();
    }

    // MEDIA PICKER
    showMediaTypePicker() {
      handleOnSelected(AssetType assetType) {
        filter.value = filter.value.copyWith(mediaType: assetType);

        mediaTypeCurrentFilterText.value = assetType == AssetType.image
            ? 'image'.t(context: context)
            : assetType == AssetType.video
            ? 'video'.t(context: context)
            : 'all'.t(context: context);
      }

      handleClear() {
        filter.value = filter.value.copyWith(mediaType: AssetType.other);

        mediaTypeCurrentFilterText.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        child: FilterBottomSheetScaffold(
          title: 'search_filter_media_type_title'.t(context: context),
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
                filterText.add('search_filter_display_option_not_in_album'.t(context: context));
              }
              break;
            case DisplayOption.archive:
              filter.value = filter.value.copyWith(display: filter.value.display.copyWith(isArchive: value));
              if (value) {
                filterText.add('archive'.t(context: context));
              }
              break;
            case DisplayOption.favorite:
              filter.value = filter.value.copyWith(display: filter.value.display.copyWith(isFavorite: value));
              if (value) {
                filterText.add('favorite'.t(context: context));
              }
              break;
          }
        });

        displayOptionCurrentFilterText.value = filterText.isEmpty ? null : filterText.join(', ');
      }

      handleClear() {
        filter.value = filter.value.copyWith(
          display: SearchDisplayFilters(isNotInAlbum: false, isArchive: false, isFavorite: false),
        );

        displayOptionCurrentFilterText.value = null;
        search();
      }

      showFilterBottomSheet(
        context: context,
        child: FilterBottomSheetScaffold(
          title: 'display_options'.t(context: context),
          onSearch: search,
          onClear: handleClear,
          child: DisplayOptionPicker(onSelect: handleOnSelect, filter: filter.value.display),
        ),
      );
    }

    handleTextSubmitted(String value) {
      filter.value = filter.value.copyWith(filename: '', context: '', description: value);

      search();
    }

    IconData getSearchPrefixIcon() => Icons.travel_explore_rounded;

    void selectSearchType(TextSearchType type) {
      textSearchType.value = type;
      searchHintText.value = switch (type) {
        TextSearchType.filename => '촬영 날짜, 장소, 설명으로 검색하세요',
        _ => '촬영 날짜, 장소, 설명으로 검색하세요',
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
      Widget buildChip({required String label, required bool selected, required VoidCallback onTap}) {
        return FilterChip(
          label: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: selected ? context.primaryColor : const Color(0xFF9CA1AD),
            ),
          ),
          selected: selected,
          onSelected: (_) => onTap(),
          backgroundColor: Colors.white,
          selectedColor: context.primaryColor.withOpacity(0.12),
          shape: StadiumBorder(
            side: BorderSide(color: selected ? context.primaryColor : context.colorScheme.outline.withAlpha(80)),
          ),
          showCheckmark: false,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 10),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            buildChip(
              label: 'search_by_description'.t(context: context),
              selected: true,
              onTap: () => selectSearchType(TextSearchType.description),
            ),
            buildChip(
              label: dateRangeCurrentFilterText.value ?? '촬영 날짜',
              selected: dateRangeCurrentFilterText.value != null,
              onTap: showDatePicker,
            ),
            buildChip(
              label: locationCurrentFilterText.value ?? '촬영 장소',
              selected: locationCurrentFilterText.value != null,
              onTap: showLocationPicker,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F4F6),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Icon(Icons.search_rounded, color: Color(0xFFB6BAC6), size: 20),
                            ),
                            Expanded(
                              child: TextField(
                                controller: textSearchController,
                                focusNode: ref.watch(searchInputFocusProvider),
                                onSubmitted: handleTextSubmitted,
                                style: getTextStyle(14, FontWeight.w500, color: PicstouchPalette.textPrimary),
                                decoration: InputDecoration(
                                  filled: true,
                                  isCollapsed: true,
                                  fillColor: Colors.transparent,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  hintText: searchHintText.value,
                                ),
                              ),
                            ),
                            if (textSearchController.text.isNotEmpty)
                              IconButton(
                                icon: Icon(Icons.close_rounded, color: context.colorScheme.outline, size: 18),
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
                    Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: searchTypeSelector()),
                    Container(height: 8, decoration: BoxDecoration(color: Color(0xFFEEEEEE))),
                  ],
                ),
              ),
            ),
            if (isSearching.value)
              const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
            else if (hasResults)
              NotificationListener<ScrollEndNotification>(
                onNotification: (notification) {
                  final isBottomSheetNotification =
                      notification.context?.findAncestorWidgetOfExactType<DraggableScrollableSheet>() != null;

                  final metrics = notification.metrics;
                  final isVerticalScroll = metrics.axis == Axis.vertical;

                  if (metrics.pixels >= metrics.maxScrollExtent && isVerticalScroll && !isBottomSheetNotification) {
                    loadMoreSearchResult();
                  }

                  return true;
                },
                child: SliverFillRemaining(
                  child: ProviderScope(
                    overrides: [
                      timelineServiceProvider.overrideWith((ref) {
                        final timelineService = ref.watch(timelineFactoryProvider).fromAssets(searchResult.assets);
                        ref.onDispose(timelineService.dispose);
                        return timelineService;
                      }),
                    ],
                    child: Timeline(
                      key: ValueKey(searchResult.totalAssets),
                      groupBy: GroupAssetsBy.none,
                      appBar: null,
                      bottomSheet: const GeneralBottomSheet(minChildSize: 0.20),
                      snapToMonth: false,
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(child: const DefaultSearchContent()),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

class DefaultSearchContent extends StatelessWidget {
  const DefaultSearchContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 50, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 26, color: ColorPalette.primary),
          const SizedBox(height: 10),
          Text('검색어를 입력해 주세요', style: context.textTheme.titleMedium?.copyWith(color: Colors.black)),
          const SizedBox(height: 4),
          Text(
            '파일명이나 설명으로 사진을 찾을 수 있어요.',
            style: context.textTheme.bodyMedium?.copyWith(color: ColorPalette.textSecondary),
          ),
        ],
      ),
    );
  }
}
