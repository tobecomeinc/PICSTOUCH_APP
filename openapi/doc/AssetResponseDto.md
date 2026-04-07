# openapi.model.AssetResponseDto

## Load the model package
```dart
import 'package:openapi/api.dart';
```

## Properties
Name | Type | Description | Notes
------------ | ------------- | ------------- | -------------
**checksum** | **String** | base64 encoded sha1 hash | 
**createdAt** | [**DateTime**](DateTime.md) | The UTC timestamp when the asset was originally uploaded to Immich. | 
**deviceAssetId** | **String** |  | 
**deviceId** | **String** |  | 
**duplicateId** | **String** |  | [optional] 
**duration** | **String** |  | 
**exifInfo** | [**ExifResponseDto**](ExifResponseDto.md) |  | [optional] 
**fileCreatedAt** | [**DateTime**](DateTime.md) | The actual UTC timestamp when the file was created/captured, preserving timezone information. This is the authoritative timestamp for chronological sorting within timeline groups. Combined with timezone data, this can be used to determine the exact moment the photo was taken. | 
**fileModifiedAt** | [**DateTime**](DateTime.md) | The UTC timestamp when the file was last modified on the filesystem. This reflects the last time the physical file was changed, which may be different from when the photo was originally taken. | 
**hasMetadata** | **bool** |  | 
**id** | **String** |  | 
**isArchived** | **bool** |  | 
**isFavorite** | **bool** |  | 
**isOffline** | **bool** |  | 
**isTrashed** | **bool** |  | 
**libraryId** | **String** | This property was deprecated in v1.106.0 | [optional] 
**livePhotoVideoId** | **String** |  | [optional] 
**localDateTime** | [**DateTime**](DateTime.md) | The local date and time when the photo/video was taken, derived from EXIF metadata. This represents the photographer's local time regardless of timezone, stored as a timezone-agnostic timestamp. Used for timeline grouping by \"local\" days and months. | 
**originalFileName** | **String** |  | 
**originalMimeType** | **String** |  | [optional] 
**originalPath** | **String** |  | 
**owner** | [**UserResponseDto**](UserResponseDto.md) |  | [optional] 
**ownerId** | **String** |  | 
**people** | [**List<PersonWithFacesResponseDto>**](PersonWithFacesResponseDto.md) |  | [optional] [default to const []]
**resized** | **bool** | This property was deprecated in v1.113.0 | [optional] 
**stack** | [**AssetStackResponseDto**](AssetStackResponseDto.md) |  | [optional] 
**tags** | [**List<TagResponseDto>**](TagResponseDto.md) |  | [optional] [default to const []]
**thumbhash** | **String** |  | 
**type** | [**AssetTypeEnum**](AssetTypeEnum.md) |  | 
**unassignedFaces** | [**List<AssetFaceWithoutPersonResponseDto>**](AssetFaceWithoutPersonResponseDto.md) |  | [optional] [default to const []]
**updatedAt** | [**DateTime**](DateTime.md) | The UTC timestamp when the asset record was last updated in the database. This is automatically maintained by the database and reflects when any field in the asset was last modified. | 
**visibility** | [**AssetVisibility**](AssetVisibility.md) |  | 

[[Back to Model list]](../README.md#documentation-for-models) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to README]](../README.md)


