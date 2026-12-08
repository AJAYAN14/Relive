/// 核心媒体实体模型。
class MediaItem {
  /// 创建一个媒体实体实例。
  const MediaItem({
    required this.id,
    required this.uri,
    required this.type,
    required this.dateAdded,
    required this.size,
    required this.width,
    required this.height,
    required this.mimeType,
    this.displayName = '',
    this.resolution = '',
    this.camera = '--',
    this.iso = '--',
    this.shutter = '--',
    this.focalLength = '--',
    this.aperture = '--',
    this.location = 'Unknown Location',
    this.isLivePhoto = false,
    this.livePhotoVideoUri,
    this.livePhotoVideoId,
    this.path,
    this.bucketName = '',
    this.duration = 0,
  });

  /// 从原生通道或映射数据反序列化媒体实体。
  factory MediaItem.fromMap(Map<String, Object?> map) {
    final liveUriRaw = map['livePhotoVideoUri'] as String?;
    return MediaItem(
      id: (map['id'] as num).toInt(),
      uri: Uri.parse(map['uri']! as String),
      type: map['type']! as String,
      dateAdded: (map['dateAdded'] as num).toInt(),
      size: (map['size'] as num).toInt(),
      width: (map['width'] as num).toInt(),
      height: (map['height'] as num).toInt(),
      mimeType: map['mimeType']! as String,
      displayName: (map['displayName'] as String?) ?? '',
      resolution: (map['resolution'] as String?) ?? '',
      camera: (map['camera'] as String?) ?? '--',
      iso: (map['iso'] as String?) ?? '--',
      shutter: (map['shutter'] as String?) ?? '--',
      focalLength: (map['focalLength'] as String?) ?? '--',
      aperture: (map['aperture'] as String?) ?? '--',
      location: (map['location'] as String?) ?? 'Unknown Location',
      isLivePhoto: (map['isLivePhoto'] as bool?) ?? false,
      livePhotoVideoUri:
          liveUriRaw == null || liveUriRaw.isEmpty ? null : Uri.parse(liveUriRaw),
      livePhotoVideoId: (map['livePhotoVideoId'] as num?)?.toInt(),
      path: map['path'] as String?,
      bucketName: (map['bucketName'] as String?) ?? '',
      duration: (map['duration'] as num?)?.toInt() ?? 0,
    );
  }

  /// 媒体唯一标识符。
  final int id;

  /// 媒体资源 URI。
  final Uri uri;

  /// 媒体类别（"photo" 或 "video"）。
  final String type;

  /// 添加时间戳（秒或毫秒按来源约定）。
  final int dateAdded;

  /// 文件大小（字节）。
  final int size;

  /// 媒体宽度像素。
  final int width;

  /// 媒体高度像素。
  final int height;

  /// 媒体 MIME 类型。
  final String mimeType;

  /// 文件显示名称。
  final String displayName;

  /// 分辨率描述文本。
  final String resolution;

  /// 拍摄设备信息。
  final String camera;

  /// ISO 感光度。
  final String iso;

  /// 快门时间。
  final String shutter;

  /// 焦距。
  final String focalLength;

  /// 光圈值。
  final String aperture;

  /// 拍摄地理位置描述。
  final String location;

  /// 是否为实况照片。
  final bool isLivePhoto;

  /// 实况照片关联视频 URI。
  final Uri? livePhotoVideoUri;

  /// 实况照片关联视频唯一标识。
  final int? livePhotoVideoId;

  /// 文件物理路径。
  final String? path;

  /// 所属相册或目录名称。
  final String bucketName;

  /// 视频时长（毫秒）。
  final int duration;

  /// 是否为视频。
  bool get isVideo => type == 'video';

  /// 是否为静态或实况照片。
  bool get isPhoto => type == 'photo';

  /// 序列化为通用映射表。
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'uri': uri.toString(),
        'type': type,
        'dateAdded': dateAdded,
        'size': size,
        'width': width,
        'height': height,
        'mimeType': mimeType,
        'displayName': displayName,
        'resolution': resolution,
        'camera': camera,
        'iso': iso,
        'shutter': shutter,
        'focalLength': focalLength,
        'aperture': aperture,
        'location': location,
        'isLivePhoto': isLivePhoto,
        'livePhotoVideoUri': livePhotoVideoUri?.toString(),
        'livePhotoVideoId': livePhotoVideoId,
        'path': path,
        'bucketName': bucketName,
        'duration': duration,
      };

  /// 返回替换部分字段后的副本。
  MediaItem copyWith({
    int? id,
    Uri? uri,
    String? type,
    int? dateAdded,
    int? size,
    int? width,
    int? height,
    String? mimeType,
    String? displayName,
    String? resolution,
    String? camera,
    String? iso,
    String? shutter,
    String? focalLength,
    String? aperture,
    String? location,
    bool? isLivePhoto,
    Uri? livePhotoVideoUri,
    int? livePhotoVideoId,
    String? path,
    String? bucketName,
    int? duration,
  }) {
    return MediaItem(
      id: id ?? this.id,
      uri: uri ?? this.uri,
      type: type ?? this.type,
      dateAdded: dateAdded ?? this.dateAdded,
      size: size ?? this.size,
      width: width ?? this.width,
      height: height ?? this.height,
      mimeType: mimeType ?? this.mimeType,
      displayName: displayName ?? this.displayName,
      resolution: resolution ?? this.resolution,
      camera: camera ?? this.camera,
      iso: iso ?? this.iso,
      shutter: shutter ?? this.shutter,
      focalLength: focalLength ?? this.focalLength,
      aperture: aperture ?? this.aperture,
      location: location ?? this.location,
      isLivePhoto: isLivePhoto ?? this.isLivePhoto,
      livePhotoVideoUri: livePhotoVideoUri ?? this.livePhotoVideoUri,
      livePhotoVideoId: livePhotoVideoId ?? this.livePhotoVideoId,
      path: path ?? this.path,
      bucketName: bucketName ?? this.bucketName,
      duration: duration ?? this.duration,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MediaItem &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            uri == other.uri &&
            type == other.type &&
            dateAdded == other.dateAdded &&
            size == other.size &&
            width == other.width &&
            height == other.height &&
            mimeType == other.mimeType &&
            displayName == other.displayName &&
            resolution == other.resolution &&
            camera == other.camera &&
            iso == other.iso &&
            shutter == other.shutter &&
            focalLength == other.focalLength &&
            aperture == other.aperture &&
            location == other.location &&
            isLivePhoto == other.isLivePhoto &&
            livePhotoVideoUri == other.livePhotoVideoUri &&
            livePhotoVideoId == other.livePhotoVideoId &&
            path == other.path &&
            bucketName == other.bucketName &&
            duration == other.duration;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        id,
        uri,
        type,
        dateAdded,
        size,
        width,
        height,
        mimeType,
        displayName,
        resolution,
        camera,
        iso,
        shutter,
        focalLength,
        aperture,
        location,
        isLivePhoto,
        livePhotoVideoUri,
        livePhotoVideoId,
        path,
        bucketName,
        duration,
      ]);
}
