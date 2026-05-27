# flutter_debug_dashboard

A reusable Flutter debug dashboard for host-provided diagnostic data.

The package does not understand business features. Host apps register modules,
update summaries and detail lists, while the dashboard handles storage limits,
search, filtering, details, copying, and optional overlay entry.

## Usage

```dart
final controller = DebugDashboardController();

controller.registerModule(DebugModule(
  id: 'image_cache',
  title: 'Image Cache',
  actions: [
    DebugAction(
      id: 'clear_gift_images',
      title: 'Clear gift image cache',
      description: 'Remove files from the gift image cache bucket.',
      destructive: true,
      onInvoke: (_) async {
        await giftImageCacheManager.emptyCache();
      },
    ),
  ],
));

controller.updateModule(
  'image_cache',
  summary: {
    'gift_image_cache': {
      'fileCount': 12,
      'totalSizeBytes': 3200000,
    },
  },
);

controller.updateModuleDetail(
  'image_cache',
  detailId: 'gift_image_cache',
  title: 'Gift image cache',
  summaryKey: 'gift_image_cache',
  fields: const ['url', 'localPath', 'exists', 'sizeBytes', 'validTill'],
  records: [
    {
      'url': 'https://example.com/a.png',
      'localPath': '/cache/a.png',
      'exists': true,
      'sizeBytes': 3200000,
      'validTill': DateTime.now().toIso8601String(),
    },
  ],
);

MaterialApp(
  home: DebugDashboardPage(controller: controller),
);
```

## Safety

- Collection and visibility are separate switches.
- Release builds default to disabled unless the host app overrides config.
- Event/error records are capped per module.
- Records, module summaries, and module details are stored locally by default through
  `shared_preferences`, so reopening the app restores historical data.
- Runtime actions are callback-based and are not persisted.
- Value masking, custom persistence, and reporting are callback-based so the
  host app owns sensitive-data handling.
