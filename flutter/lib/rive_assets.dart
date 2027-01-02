import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

class RiveAssetSpec {
  const RiveAssetSpec({required this.asset, this.artboard});

  final String asset;
  final String? artboard;
}

const walkerRiveSpec = RiveAssetSpec(asset: 'assets/rive/walker.riv', artboard: 'walker');
const titleRiveSpec = RiveAssetSpec(asset: 'assets/rive/title.riv', artboard: 'title');

const _festivalArtboards = <String, String>{
  '元旦': 'yuandan',
  '春节': 'chunjie',
  '清明': 'qingming',
  '劳动节': 'laodong',
  '端午': 'duanwu',
  '中秋': 'zhongqiu',
  '国庆': 'guoqing',
};

const _termArtboards = <String, String>{
  '立春': 'lichun',
  '雨水': 'yushui',
  '惊蛰': 'jingzhe',
  '春分': 'chunfen',
  '清明': 'qingming',
  '谷雨': 'guyu',
  '立夏': 'lixia',
  '小满': 'xiaoman',
  '芒种': 'mangzhong',
  '夏至': 'xiazhi',
  '小暑': 'xiaoshu',
  '大暑': 'dashu',
  '立秋': 'liqiu',
  '处暑': 'chushu',
  '白露': 'bailu',
  '秋分': 'qiufen',
  '寒露': 'hanlu',
  '霜降': 'shuangjiang',
  '立冬': 'lidong',
  '小雪': 'xiaoxue',
  '大雪': 'daxue',
  '冬至': 'dongzhi',
  '小寒': 'xiaohan',
  '大寒': 'dahan',
};

const _zodiacArtboards = <String, String>{
  '白羊座': 'aries',
  '金牛座': 'taurus',
  '双子座': 'gemini',
  '巨蟹座': 'cancer',
  '狮子座': 'leo',
  '处女座': 'virgo',
  '天秤座': 'libra',
  '天蝎座': 'scorpio',
  '射手座': 'sagittarius',
  '摩羯座': 'capricorn',
  '水瓶座': 'aquarius',
  '双鱼座': 'pisces',
};

enum RiveTrackCategory { festival, term, zodiac }

RiveAssetSpec? riveSpecForTrackNode(RiveTrackCategory category, String name) {
  switch (category) {
    case RiveTrackCategory.festival:
      final artboard = _festivalArtboards[name];
      if (artboard == null) return null;
      return RiveAssetSpec(asset: 'assets/rive/festivals.riv', artboard: artboard);
    case RiveTrackCategory.term:
      final artboard = _termArtboards[name];
      if (artboard == null) return null;
      return RiveAssetSpec(asset: 'assets/rive/terms.riv', artboard: artboard);
    case RiveTrackCategory.zodiac:
      final artboard = _zodiacArtboards[name];
      if (artboard == null) return null;
      return RiveAssetSpec(asset: 'assets/rive/zodiacs.riv', artboard: artboard);
  }
}

final Map<String, Future<bool>> _assetExistsCache = {};
final Map<String, rive.FileLoader> _loaderCache = {};
bool _riveReady = false;

Future<bool> _hasRiveAsset(String assetPath) {
  return _assetExistsCache.putIfAbsent(assetPath, () async {
    try {
      final data = await rootBundle.load(assetPath);
      return data.lengthInBytes > 0;
    } catch (_) {
      return false;
    }
  });
}

rive.FileLoader _fileLoaderFor(String assetPath) {
  return _loaderCache.putIfAbsent(
    assetPath,
    () => rive.FileLoader.fromAsset(assetPath, riveFactory: rive.Factory.flutter),
  );
}

Future<void> initRive() async {
  try {
    final result = await rive.RiveNative.init();
    _riveReady = result is! rive.RiveNativeInitFailed;
  } catch (err, stack) {
    _riveReady = false;
    debugPrint('初始化 Rive 失败: $err\n$stack');
  }
}

class RiveAnimationSlot extends StatefulWidget {
  const RiveAnimationSlot({
    super.key,
    required this.spec,
    required this.fallback,
  });

  final RiveAssetSpec? spec;
  final Widget fallback;

  @override
  State<RiveAnimationSlot> createState() => _RiveAnimationSlotState();
}

class _RiveAnimationSlotState extends State<RiveAnimationSlot> {
  Future<bool>? _existsFuture;

  @override
  void initState() {
    super.initState();
    _syncFuture();
  }

  @override
  void didUpdateWidget(covariant RiveAnimationSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec?.asset != widget.spec?.asset) {
      _syncFuture();
    }
  }

  void _syncFuture() {
    final asset = widget.spec?.asset;
    _existsFuture = asset == null ? null : _hasRiveAsset(asset);
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final future = _existsFuture;
    if (!_riveReady || spec == null || future == null) return widget.fallback;

    return FutureBuilder<bool>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.data != true) return widget.fallback;
        final selector = spec.artboard == null
            ? const rive.ArtboardDefault()
            : rive.ArtboardNamed(spec.artboard!);
        return rive.RiveWidgetBuilder(
          fileLoader: _fileLoaderFor(spec.asset),
          artboardSelector: selector,
          builder: (context, state) {
            return switch (state) {
              rive.RiveLoaded() => rive.RiveWidget(
                  controller: state.controller,
                  fit: rive.Fit.contain,
                ),
              rive.RiveLoading() || rive.RiveFailed() => widget.fallback,
            };
          },
        );
      },
    );
  }
}
