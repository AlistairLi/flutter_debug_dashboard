import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_debug_dashboard/flutter_debug_dashboard.dart';

/// 示例入口，初始化 Dashboard 示例数据并启动 App。
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DemoCacheDebugService.initialize();
  runApp(const DebugDashboardExampleApp());
}

/// Debug Dashboard 示例 App。
class DebugDashboardExampleApp extends StatelessWidget {
  /// 创建 Debug Dashboard 示例 App。
  const DebugDashboardExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Debug Dashboard Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const DemoHomePage(),
    );
  }
}

/// 示例首页，用按钮模拟宿主 App 的缓存行为。
class DemoHomePage extends StatefulWidget {
  /// 创建示例首页。
  const DemoHomePage({super.key});

  @override
  State<DemoHomePage> createState() => _DemoHomePageState();
}

/// 示例首页状态，负责触发模拟缓存操作并打开 Dashboard。
class _DemoHomePageState extends State<DemoHomePage> {
  /// 用于生成不同示例图片 URL 的递增计数。
  int _requestIndex = 0;

  /// 首页中展示的最近一次模拟操作说明。
  String _lastAction = 'Example data is ready.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        DebugDashboardOverlay.show(context);
      }
    });
  }

  @override
  void dispose() {
    DebugDashboardOverlay.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Dashboard Example'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Open dashboard',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: _openDashboard,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            'Generic image cache integration',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'This example mirrors a host app integration: register a module, '
            'publish bucket summaries, publish per-bucket detail records, '
            'record cache events, and expose host-provided actions.',
          ),
          const SizedBox(height: 16),
          _ActionButton(
            icon: Icons.dashboard_customize_outlined,
            label: 'Open Debug Dashboard',
            onPressed: _openDashboard,
          ),
          _ActionButton(
            icon: Icons.image_outlined,
            label: 'Simulate primary image load',
            onPressed: () => _loadImage(DemoCacheBucket.primaryImage),
          ),
          _ActionButton(
            icon: Icons.crop_square_outlined,
            label: 'Simulate thumbnail image load',
            onPressed: () => _loadImage(DemoCacheBucket.thumbnailImage),
          ),
          _ActionButton(
            icon: Icons.error_outline,
            label: 'Simulate failed image load',
            onPressed: _loadFailedImage,
          ),
          _ActionButton(
            icon: Icons.refresh,
            label: 'Refresh cache snapshot',
            onPressed: _refreshSnapshot,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_lastAction),
            ),
          ),
        ],
      ),
    );
  }

  /// 模拟指定缓存桶成功加载一张网络图片。
  Future<void> _loadImage(DemoCacheBucket bucket) async {
    final url = _nextImageUrl();
    await DemoImageCacheManager.loadImage(bucket, url);
    await DemoCacheDebugService.refresh();
    if (!mounted) {
      return;
    }
    setState(() {
      _lastAction = 'Loaded ${_bucketLabel(bucket)} image:\n$url';
    });
  }

  /// 模拟一次网络图片加载失败，并写入 Dashboard 错误记录。
  Future<void> _loadFailedImage() async {
    final url = _nextImageUrl();
    await DemoImageCacheManager.loadImage(
      DemoCacheBucket.primaryImage,
      url,
      fail: true,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _lastAction = 'Recorded a failed image load:\n$url';
    });
  }

  /// 手动刷新 Dashboard 中展示的缓存快照。
  Future<void> _refreshSnapshot() async {
    await DemoCacheDebugService.refresh();
    if (!mounted) {
      return;
    }
    setState(() {
      _lastAction = 'Cache snapshot refreshed at ${DateTime.now()}.';
    });
  }

  /// 打开 Debug Dashboard 页面。
  void _openDashboard() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DebugDashboardPage(controller: DebugDashboard.instance),
      ),
    );
  }

  /// 生成下一张示例图片 URL。
  String _nextImageUrl() {
    final imageId = 100 + (_requestIndex % 50);
    _requestIndex++;
    return 'https://picsum.photos/id/$imageId/240/160';
  }
}

/// 示例首页中的统一操作按钮。
class _ActionButton extends StatelessWidget {
  /// 创建一个带图标的示例操作按钮。
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  /// 按钮左侧展示的图标。
  final IconData icon;

  /// 按钮展示文本。
  final String label;

  /// 点击按钮时执行的回调。
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton.icon(
        icon: Icon(icon),
        label: Text(label),
        onPressed: onPressed,
      ),
    );
  }
}

/// 示例缓存调试服务，演示宿主 App 如何把业务数据接入 Dashboard。
class DemoCacheDebugService {
  DemoCacheDebugService._();

  /// Debug Dashboard 中图片缓存模块的稳定 ID。
  static const moduleId = 'image_cache_buckets';

  /// 主图缓存桶详情列表 ID。
  static const _primaryDetailId = 'primary_image_cache_bucket';

  /// 缩略图缓存桶详情列表 ID。
  static const _thumbnailDetailId = 'thumbnail_image_cache_bucket';

  /// 缓存条目详情页需要展示的字段列表。
  static const _entryFields = <String>[
    'url',
    'localPath',
    'exists',
    'sizeBytes',
    'validTill',
    'touched',
  ];

  /// 标记示例调试服务是否已经初始化。
  static bool _initialized = false;

  /// 用于合并短时间内多次缓存事件的延迟刷新定时器。
  static Timer? _refreshTimer;

  /// 初始化 Dashboard 配置、模块定义、操作按钮和事件回调。
  static void initialize() {
    if (_initialized) {
      return;
    }
    _initialized = true;
    DebugDashboard.configure(
      const DebugDashboardConfig(
        collectEnabled: true,
        visibleEnabled: true,
        storageKey: 'debug_dashboard_example_snapshot',
      ),
    );
    DebugDashboard.registerModule(
      DebugModule(
        id: moduleId,
        title: 'Image Cache Buckets',
        description:
            'Local cache entries from primary_image_cache and '
            'thumbnail_image_cache.',
        tags: const <String>['cache', 'image', 'bucket'],
        actions: <DebugAction>[
          DebugAction(
            id: 'seed_demo_cache_data',
            title: 'Seed demo cache data',
            description: 'Adds example image cache entries to both buckets.',
            onInvoke: (_) => seedDemoCacheData(),
          ),
          DebugAction(
            id: 'clear_thumbnail_cache_bucket',
            title: 'Clear thumbnail cache bucket',
            description: 'Remove all entries from thumbnail_image_cache.',
            destructive: true,
            onInvoke: (_) => clearThumbnailCacheBucket(),
          ),
        ],
      ),
    );
    DemoImageCacheManager.debugEventSink = _onCacheDebugEvent;
    seedDemoCacheData();
  }

  /// 写入一组初始示例缓存数据，方便打开 Dashboard 后立即看到内容。
  static Future<void> seedDemoCacheData() async {
    await DemoImageCacheManager.loadImage(
      DemoCacheBucket.primaryImage,
      'https://picsum.photos/id/30/240/160',
    );
    await DemoImageCacheManager.loadImage(
      DemoCacheBucket.primaryImage,
      'https://picsum.photos/id/31/240/160',
    );
    await DemoImageCacheManager.loadImage(
      DemoCacheBucket.thumbnailImage,
      'https://picsum.photos/id/32/120/120',
    );
    await refresh();
  }

  /// 读取模拟缓存桶数据，并刷新 Dashboard 的 Overview 和详情列表。
  static Future<void> refresh() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    if (!DebugDashboard.collectEnabled) {
      return;
    }
    final primarySnapshot = DemoImageCacheManager.cacheFor(
      DemoCacheBucket.primaryImage,
    ).snapshot();
    final thumbnailSnapshot = DemoImageCacheManager.cacheFor(
      DemoCacheBucket.thumbnailImage,
    ).snapshot();
    DebugDashboard.updateModule(
      moduleId,
      status: DebugModuleStatus.normal,
      summary: <String, Object?>{
        'primary_image_cache': primarySnapshot.summary,
        'thumbnail_image_cache': thumbnailSnapshot.summary,
        'updatedAt': DateTime.now().toIso8601String(),
      },
    );
    DebugDashboard.updateModuleDetail(
      moduleId,
      detailId: _primaryDetailId,
      title: 'primary_image_cache',
      summaryKey: 'primary_image_cache',
      imageUrlKey: 'url',
      summaryFields: const <String>['url', 'localPath'],
      records: primarySnapshot.entries,
      fields: _entryFields,
    );
    DebugDashboard.updateModuleDetail(
      moduleId,
      detailId: _thumbnailDetailId,
      title: 'thumbnail_image_cache',
      summaryKey: 'thumbnail_image_cache',
      imageUrlKey: 'url',
      summaryFields: const <String>['url', 'localPath'],
      records: thumbnailSnapshot.entries,
      fields: _entryFields,
    );
  }

  /// 清空缩略图缓存桶，并刷新 Dashboard 数据。
  static Future<void> clearThumbnailCacheBucket() async {
    await DemoImageCacheManager.cacheFor(
      DemoCacheBucket.thumbnailImage,
    ).clear();
    await refresh();
  }

  /// 接收模拟缓存管理器上报的事件，并转换成 Dashboard 记录。
  static void _onCacheDebugEvent(DemoCacheDebugEvent event) {
    if (!DebugDashboard.collectEnabled) {
      return;
    }
    switch (event.type) {
      case DemoCacheDebugEventType.getFile:
        _recordGetFileEvent(event);
      case DemoCacheDebugEventType.networkLoad:
        _recordNetworkLoadEvent(event);
    }
    _scheduleRefresh();
  }

  /// 记录 getFile 失败事件；成功事件只触发详情刷新，不单独写记录。
  static void _recordGetFileEvent(DemoCacheDebugEvent event) {
    if (event.success) {
      return;
    }
    DebugDashboard.addRecord(
      DebugRecord(
        moduleId: moduleId,
        type: DebugRecordType.error,
        level: DebugRecordLevel.error,
        title: 'Image cache getFile failed',
        message: event.error?.toString(),
        summary: <String, Object?>{
          'url': event.url,
          'bucket': _bucketLabel(event.bucket),
          'durationMs': event.durationMs,
        },
      ),
    );
  }

  /// 记录从网络加载图片缓存的成功或失败事件。
  static void _recordNetworkLoadEvent(DemoCacheDebugEvent event) {
    DebugDashboard.addRecord(
      DebugRecord(
        moduleId: moduleId,
        type: event.success ? DebugRecordType.event : DebugRecordType.error,
        level: event.success ? DebugRecordLevel.info : DebugRecordLevel.error,
        title: event.success
            ? 'Cache network image loaded'
            : 'Cache network image load failed',
        message: event.error?.toString(),
        summary: <String, Object?>{
          'url': event.url,
          'bucket': _bucketLabel(event.bucket),
          'success': event.success,
          'durationMs': event.durationMs,
          'statusCode': event.statusCode,
          'bytes': event.bytes,
        },
      ),
    );
  }

  /// 安排一次延迟刷新，避免连续缓存事件导致频繁重建详情列表。
  static void _scheduleRefresh() {
    if (!DebugDashboard.collectEnabled || _refreshTimer?.isActive == true) {
      return;
    }
    _refreshTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(refresh());
    });
  }
}

/// 示例图片缓存管理器，模拟宿主 App 中统一管理多个缓存桶的入口。
class DemoImageCacheManager {
  DemoImageCacheManager._();

  /// 缓存调试事件回调，由调试服务注册。
  static DemoCacheDebugEventSink? debugEventSink;

  /// 示例中维护的全部缓存桶。
  static final Map<DemoCacheBucket, DemoImageCacheBucket> _buckets =
      <DemoCacheBucket, DemoImageCacheBucket>{
        DemoCacheBucket.primaryImage: DemoImageCacheBucket(
          bucket: DemoCacheBucket.primaryImage,
          cacheKey: 'primary_image_cache',
          maxEntries: 1000,
          stalePeriod: const Duration(days: 30),
        ),
        DemoCacheBucket.thumbnailImage: DemoImageCacheBucket(
          bucket: DemoCacheBucket.thumbnailImage,
          cacheKey: 'thumbnail_image_cache',
          maxEntries: 300,
          stalePeriod: const Duration(days: 7),
        ),
      };

  /// 返回指定类型的缓存桶实例。
  static DemoImageCacheBucket cacheFor(DemoCacheBucket bucket) {
    return _buckets[bucket]!;
  }

  /// 模拟从缓存或网络加载一张图片。
  static Future<void> loadImage(
    DemoCacheBucket bucket,
    String url, {
    bool fail = false,
  }) {
    return cacheFor(bucket).loadImage(url, fail: fail);
  }

  /// 向已注册的调试服务转发缓存事件。
  static void notifyDebugEvent(DemoCacheDebugEvent event) {
    debugEventSink?.call(event);
  }
}

/// 单个示例图片缓存桶，负责保存模拟缓存条目并生成快照。
class DemoImageCacheBucket {
  /// 创建示例图片缓存桶。
  DemoImageCacheBucket({
    required this.bucket,
    required this.cacheKey,
    required this.maxEntries,
    required this.stalePeriod,
  });

  /// 当前缓存桶类型。
  final DemoCacheBucket bucket;

  /// 当前缓存桶的缓存 key。
  final String cacheKey;

  /// 当前缓存桶允许保留的最大条目数量。
  final int maxEntries;

  /// 当前缓存桶条目的过期周期。
  final Duration stalePeriod;

  /// 当前缓存桶中的模拟缓存条目。
  final List<DemoImageCacheEntry> _entries = <DemoImageCacheEntry>[];

  /// 用于生成模拟文件大小的随机数生成器。
  final Random _random = Random();

  /// 模拟加载图片，并根据结果写入缓存条目或失败事件。
  Future<void> loadImage(String url, {bool fail = false}) async {
    final startedAt = DateTime.now();
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final durationMs = DateTime.now().difference(startedAt).inMilliseconds;
    if (fail) {
      DemoImageCacheManager.notifyDebugEvent(
        DemoCacheDebugEvent(
          type: DemoCacheDebugEventType.networkLoad,
          url: url,
          bucket: bucket,
          success: false,
          durationMs: durationMs,
          statusCode: 503,
          error: StateError('Demo network failure'),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final sizeBytes = 40 * 1024 + _random.nextInt(260 * 1024);
    final existingIndex = _entries.indexWhere((entry) => entry.url == url);
    final entry = DemoImageCacheEntry(
      url: url,
      key: url.hashCode.toString(),
      localPath:
          '/data/user/0/com.example.app/cache/$cacheKey/${url.hashCode}.jpg',
      exists: true,
      sizeBytes: sizeBytes,
      validTill: now.add(stalePeriod),
      touched: now,
    );
    if (existingIndex >= 0) {
      _entries[existingIndex] = entry;
    } else {
      _entries.add(entry);
    }
    while (_entries.length > maxEntries) {
      _entries.removeAt(0);
    }
    DemoImageCacheManager.notifyDebugEvent(
      DemoCacheDebugEvent(
        type: DemoCacheDebugEventType.networkLoad,
        url: url,
        bucket: bucket,
        success: true,
        durationMs: durationMs,
        statusCode: 200,
        bytes: sizeBytes,
      ),
    );
  }

  /// 清空当前缓存桶中的所有模拟条目。
  Future<void> clear() async {
    _entries.clear();
  }

  /// 生成当前缓存桶的 Dashboard 快照。
  DemoCacheBucketSnapshot snapshot() {
    final entries = _entries.map((entry) => entry.toDebugMap()).toList()
      ..sort((a, b) {
        final aTouched = DateTime.tryParse(a['touched']?.toString() ?? '');
        final bTouched = DateTime.tryParse(b['touched']?.toString() ?? '');
        if (aTouched != null && bTouched != null) {
          return bTouched.compareTo(aTouched);
        }
        return (a['url'] ?? '').toString().compareTo(
          (b['url'] ?? '').toString(),
        );
      });
    return DemoCacheBucketSnapshot(
      bucket: bucket,
      cacheKey: cacheKey,
      maxEntries: maxEntries,
      stalePeriod: stalePeriod,
      entries: entries,
    );
  }
}

/// 单条示例图片缓存记录。
class DemoImageCacheEntry {
  /// 创建示例图片缓存记录。
  const DemoImageCacheEntry({
    required this.url,
    required this.key,
    required this.localPath,
    required this.exists,
    required this.sizeBytes,
    required this.validTill,
    required this.touched,
  });

  /// 图片原始 URL。
  final String url;

  /// 缓存条目的唯一 key。
  final String key;

  /// 模拟的本地缓存文件路径。
  final String localPath;

  /// 本地缓存文件是否存在。
  final bool exists;

  /// 本地缓存文件大小，单位为 bytes。
  final int sizeBytes;

  /// 缓存条目的有效期。
  final DateTime validTill;

  /// 缓存条目最近一次被访问或更新的时间。
  final DateTime touched;

  /// 转换成 Dashboard 详情列表可展示的 Map 数据。
  Map<String, Object?> toDebugMap() {
    return <String, Object?>{
      'url': url,
      'key': key,
      'localPath': localPath,
      'exists': exists,
      'sizeBytes': sizeBytes,
      'validTill': validTill.toIso8601String(),
      'touched': touched.toIso8601String(),
    };
  }
}

/// 单个示例缓存桶的快照数据。
class DemoCacheBucketSnapshot {
  /// 创建示例缓存桶快照。
  const DemoCacheBucketSnapshot({
    required this.bucket,
    required this.cacheKey,
    required this.maxEntries,
    required this.stalePeriod,
    required this.entries,
  });

  /// 当前快照对应的缓存桶。
  final DemoCacheBucket bucket;

  /// 当前缓存桶的缓存 key。
  final String cacheKey;

  /// 当前缓存桶允许保留的最大条目数量。
  final int maxEntries;

  /// 当前缓存桶条目的过期周期。
  final Duration stalePeriod;

  /// 当前缓存桶的详情条目列表。
  final List<Map<String, Object?>> entries;

  /// 转换成 Dashboard Overview 中展示的汇总数据。
  Map<String, Object?> get summary {
    return <String, Object?>{
      'bucket': _bucketLabel(bucket),
      'cacheKey': cacheKey,
      'fileCount': entries.where((entry) => entry['exists'] == true).length,
      'totalSizeBytes': entries.fold<int>(
        0,
        (total, entry) => total + (entry['sizeBytes'] as int? ?? 0),
      ),
      'maxEntries': maxEntries,
      'stalePeriodDays': stalePeriod.inDays,
      'stalePeriodSeconds': stalePeriod.inSeconds,
    };
  }
}

/// 示例缓存桶类型。
enum DemoCacheBucket { primaryImage, thumbnailImage }

/// 示例缓存调试事件类型。
enum DemoCacheDebugEventType { getFile, networkLoad }

/// 示例缓存调试事件，表达一次缓存读取或网络加载结果。
class DemoCacheDebugEvent {
  /// 创建示例缓存调试事件。
  const DemoCacheDebugEvent({
    required this.type,
    required this.url,
    required this.bucket,
    required this.success,
    required this.durationMs,
    this.statusCode,
    this.bytes,
    this.error,
  });

  /// 事件类型。
  final DemoCacheDebugEventType type;

  /// 本次事件关联的图片 URL。
  final String url;

  /// 本次事件所属的缓存桶。
  final DemoCacheBucket bucket;

  /// 本次事件是否成功。
  final bool success;

  /// 本次事件耗时，单位为毫秒。
  final int durationMs;

  /// 网络请求状态码，若没有网络响应则为空。
  final int? statusCode;

  /// 本次网络加载的字节数，失败或未知时为空。
  final int? bytes;

  /// 本次事件关联的错误对象。
  final Object? error;
}

/// 示例缓存调试事件回调签名。
typedef DemoCacheDebugEventSink = void Function(DemoCacheDebugEvent event);

/// 将示例缓存桶枚举转换成 Dashboard 中展示的简短名称。
String _bucketLabel(DemoCacheBucket bucket) {
  return switch (bucket) {
    DemoCacheBucket.primaryImage => 'primaryImage',
    DemoCacheBucket.thumbnailImage => 'thumbnailImage',
  };
}
