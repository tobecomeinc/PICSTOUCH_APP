enum AdPlacement { betweenPhotos, betweenAlbumDetail, unknown }

class AdResponseDto {
  final String id;
  final String name;
  final String brand;
  final String startDate;
  final String endDate;
  final AdPlacement placement;
  final String status;
  final String? ctaLink;
  final num impressionGoal;
  final num clickRate;
  final String createdAt;
  final String updatedAt;
  final String? imageUrl;
  final String? imageUpdatedAt;

  const AdResponseDto({
    required this.id,
    required this.name,
    required this.brand,
    required this.startDate,
    required this.endDate,
    required this.placement,
    required this.status,
    required this.impressionGoal,
    required this.clickRate,
    required this.createdAt,
    required this.updatedAt,
    this.ctaLink,
    this.imageUrl,
    this.imageUpdatedAt,
  });

  factory AdResponseDto.fromJson(Map<String, dynamic> json) {
    return AdResponseDto(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      placement: _parsePlacement(json['placement']?.toString()),
      status: json['status']?.toString() ?? '',
      ctaLink: json['ctaLink']?.toString(),
      impressionGoal: json['impressionGoal'] ?? 0,
      clickRate: json['clickRate'] ?? 0,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      imageUpdatedAt: json['imageUpdatedAt']?.toString(),
    );
  }

  static AdPlacement _parsePlacement(String? value) {
    return switch (value) {
      'between_photos' || 'between-photos' => AdPlacement.betweenPhotos,
      'between_album_detail' || 'between-album-detail' => AdPlacement.betweenAlbumDetail,
      _ => AdPlacement.unknown,
    };
  }
}
