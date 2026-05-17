import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'platform_bridge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NativeFlutterSampleApp());
}

String get _nativeLanguageLabel {
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return 'Swift';
    case TargetPlatform.android:
      return 'Kotlin';
    default:
      return '原生';
  }
}

class NativeFlutterSampleApp extends StatelessWidget {
  const NativeFlutterSampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Native Flutter Sample',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const BridgeDemoPage(),
    );
  }
}

class BridgeDemoPage extends StatefulWidget {
  const BridgeDemoPage({super.key});

  @override
  State<BridgeDemoPage> createState() => _BridgeDemoPageState();
}

class _BridgeDemoPageState extends State<BridgeDemoPage> {
  String _platformVersion = '尚未查詢';
  String _sumResult = '尚未計算';
  String _nativeEvent = '尚未收到原生事件';
  bool _tickerRunning = false;
  bool _busy = false;

  String get _nativeLabel => _nativeLanguageLabel;

  @override
  void initState() {
    super.initState();
    PlatformBridge.setNativeEventHandler(_handleNativeEvent);
  }

  @override
  void dispose() {
    PlatformBridge.setNativeEventHandler(null);
    super.dispose();
  }

  Future<dynamic> _handleNativeEvent(MethodCall call) async {
    if (call.method == 'onNativeTick') {
      final count = call.arguments is Map
          ? (call.arguments as Map)['count']
          : call.arguments;
      if (!mounted) {
        return null;
      }
      setState(() {
        _nativeEvent = '$_nativeLabel 推送 tick #$count';
      });
    }
    return null;
  }

  Future<void> _runNativeCall(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('平台通道錯誤：${error.message ?? error.code}')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _queryPlatformVersion() async {
    await _runNativeCall(() async {
      final version = await PlatformBridge.getPlatformVersion();
      if (!mounted) {
        return;
      }
      setState(() => _platformVersion = version);
    });
  }

  Future<void> _calculateOnNative() async {
    await _runNativeCall(() async {
      final sum = await PlatformBridge.addNumbers(17, 25);
      if (!mounted) {
        return;
      }
      setState(() => _sumResult = '17 + 25 = $sum');
    });
  }

  Future<void> _toggleNativeTicker() async {
    await _runNativeCall(() async {
      if (_tickerRunning) {
        await PlatformBridge.stopNativeTicker();
      } else {
        await PlatformBridge.startNativeTicker();
      }
      if (!mounted) {
        return;
      }
      setState(() => _tickerRunning = !_tickerRunning);
    });
  }

  @override
  Widget build(BuildContext context) {
    final native = _nativeLabel;
    return Scaffold(
      appBar: AppBar(
        title: Text('$native ↔ Flutter 範例'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'MethodChannel：com.example.android_flutter_sample/native',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text('目前平台：$native（Android Kotlin / iOS Swift 共用同一 Dart API）'),
          const SizedBox(height: 16),
          _InfoCard(title: '平台版本', value: _platformVersion),
          const SizedBox(height: 12),
          _InfoCard(title: '原生加法結果', value: _sumResult),
          const SizedBox(height: 12),
          _InfoCard(title: '原生推送事件', value: _nativeEvent),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _queryPlatformVersion,
            child: Text('Flutter 呼叫 $native：getPlatformVersion'),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _busy ? null : _calculateOnNative,
            child: Text('Flutter 呼叫 $native：addNumbers'),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _busy ? null : _toggleNativeTicker,
            child: Text(
              _tickerRunning
                  ? '停止 $native 每秒推送 onNativeTick'
                  : '啟動 $native 每秒推送 onNativeTick',
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(value),
          ],
        ),
      ),
    );
  }
}
