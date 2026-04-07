//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

import 'package:openapi/api.dart';
import 'package:test/test.dart';


/// tests for AssetsApi
void main() {
  // final instance = AssetsApi();

  group('tests for AssetsApi', () {
    // checkBulkUpload
    //
    // Checks if assets exist by checksums. This endpoint requires the `asset.upload` permission.
    //
    //Future<AssetBulkUploadCheckResponseDto> checkBulkUpload(AssetBulkUploadCheckDto assetBulkUploadCheckDto) async
    test('test checkBulkUpload', () async {
      // TODO
    });

    // checkExistingAssets
    //
    // Checks if multiple assets exist on the server and returns all existing - used by background backup
    //
    //Future<CheckExistingAssetsResponseDto> checkExistingAssets(CheckExistingAssetsDto checkExistingAssetsDto) async
    test('test checkExistingAssets', () async {
      // TODO
    });

    // This endpoint requires the `asset.update` permission.
    //
    //Future deleteAssetMetadata(String id, AssetMetadataKey key) async
    test('test deleteAssetMetadata', () async {
      // TODO
    });

    // This endpoint requires the `asset.delete` permission.
    //
    //Future deleteAssets(AssetBulkDeleteDto assetBulkDeleteDto) async
    test('test deleteAssets', () async {
      // TODO
    });

    // This endpoint requires the `asset.download` permission.
    //
    //Future<MultipartFile> downloadAsset(String id, { String key, String slug }) async
    test('test downloadAsset', () async {
      // TODO
    });

    // getAllUserAssetsByDeviceId
    //
    // Get all asset of a device that are in the database, ID only.
    //
    //Future<List<String>> getAllUserAssetsByDeviceId(String deviceId) async
    test('test getAllUserAssetsByDeviceId', () async {
      // TODO
    });

    // This endpoint requires the `asset.read` permission.
    //
    //Future<AssetResponseDto> getAssetInfo(String id, { String key, String slug }) async
    test('test getAssetInfo', () async {
      // TODO
    });

    // This endpoint requires the `asset.read` permission.
    //
    //Future<List<AssetMetadataResponseDto>> getAssetMetadata(String id) async
    test('test getAssetMetadata', () async {
      // TODO
    });

    // This endpoint requires the `asset.read` permission.
    //
    //Future<AssetMetadataResponseDto> getAssetMetadataByKey(String id, AssetMetadataKey key) async
    test('test getAssetMetadataByKey', () async {
      // TODO
    });

    // This endpoint requires the `asset.statistics` permission.
    //
    //Future<AssetStatsResponseDto> getAssetStatistics({ bool isFavorite, bool isTrashed, AssetVisibility visibility }) async
    test('test getAssetStatistics', () async {
      // TODO
    });

    // This property was deprecated in v1.116.0. This endpoint requires the `asset.read` permission.
    //
    //Future<List<AssetResponseDto>> getRandom({ num count }) async
    test('test getRandom', () async {
      // TODO
    });

    // This endpoint requires the `asset.view` permission.
    //
    //Future<MultipartFile> playAssetVideo(String id, { String key, String slug }) async
    test('test playAssetVideo', () async {
      // TODO
    });

    // Replace the asset with new file, without changing its id
    //
    // This property was deprecated in v1.142.0. Replace the asset with new file, without changing its id. This endpoint requires the `asset.replace` permission.
    //
    //Future<AssetMediaResponseDto> replaceAsset(String id, MultipartFile assetData, String deviceAssetId, String deviceId, DateTime fileCreatedAt, DateTime fileModifiedAt, { String key, String slug, String duration, String filename }) async
    test('test replaceAsset', () async {
      // TODO
    });

    //Future runAssetJobs(AssetJobsDto assetJobsDto) async
    test('test runAssetJobs', () async {
      // TODO
    });

    // This endpoint requires the `asset.update` permission.
    //
    //Future<AssetResponseDto> updateAsset(String id, UpdateAssetDto updateAssetDto) async
    test('test updateAsset', () async {
      // TODO
    });

    // This endpoint requires the `asset.update` permission.
    //
    //Future<List<AssetMetadataResponseDto>> updateAssetMetadata(String id, AssetMetadataUpsertDto assetMetadataUpsertDto) async
    test('test updateAssetMetadata', () async {
      // TODO
    });

    // This endpoint requires the `asset.update` permission.
    //
    //Future updateAssets(AssetBulkUpdateDto assetBulkUpdateDto) async
    test('test updateAssets', () async {
      // TODO
    });

    // This endpoint requires the `asset.upload` permission.
    //
    //Future<AssetMediaResponseDto> uploadAsset(MultipartFile assetData, String deviceAssetId, String deviceId, DateTime fileCreatedAt, DateTime fileModifiedAt, List<AssetMetadataUpsertItemDto> metadata, { String key, String slug, String xImmichChecksum, String duration, String filename, bool isFavorite, String livePhotoVideoId, MultipartFile sidecarData, AssetVisibility visibility }) async
    test('test uploadAsset', () async {
      // TODO
    });

    // This endpoint requires the `asset.view` permission.
    //
    //Future<MultipartFile> viewAsset(String id, { String key, AssetMediaSize size, String slug }) async
    test('test viewAsset', () async {
      // TODO
    });

  });
}
