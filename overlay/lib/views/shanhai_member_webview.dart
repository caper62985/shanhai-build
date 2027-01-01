import 'dart:io';

import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

const _memberPortalUri = 'https://panel.724120.xyz';

class ShanhaiMemberWebView extends StatefulWidget {
  const ShanhaiMemberWebView({super.key});

  @override
  State<ShanhaiMemberWebView> createState() => _ShanhaiMemberWebViewState();
}

class _ShanhaiMemberWebViewState extends State<ShanhaiMemberWebView> {
  late final WebViewController _controller;
  var _browserOpened = false;
  var _openingBrowser = false;
  String? _openError;

  bool get _useExternalBrowser => Platform.isWindows;

  @override
  void initState() {
    super.initState();
    if (_useExternalBrowser) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openMemberPortal());
    } else {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onWebResourceError: (error) {
              // Keep the WebView's native error state visible.
            },
          ),
        )
        ..loadRequest(Uri.parse(_memberPortalUri));
    }
  }

  Future<void> _openMemberPortal() async {
    if (_openingBrowser || !mounted) return;
    setState(() {
      _openingBrowser = true;
      _openError = null;
    });
    try {
      final opened = await launchUrl(
        Uri.parse(_memberPortalUri),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      setState(() {
        _browserOpened = opened;
        if (!opened) _openError = '无法调用系统默认浏览器，请检查 Windows 默认浏览器设置后重试。';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _openError = '打开会员网站失败，请检查网络和 Windows 默认浏览器设置。');
    } finally {
      if (mounted) setState(() => _openingBrowser = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_useExternalBrowser) {
      return Scaffold(
        title: '会员中心',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '云际会员中心',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Windows 版将在系统默认浏览器中打开会员网站。账号登录与订阅同步仍可在 App 内完成。',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (_openError != null)
                  Text(
                    _openError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFB3261E)),
                  )
                else if (_browserOpened)
                  const Text('已请求打开浏览器；如果没有弹出，请点击下方按钮重试。'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _openingBrowser ? null : _openMemberPortal,
                  child: Text(_openingBrowser ? '正在打开…' : '打开会员网站'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      title: '会员中心',
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFFFFF0D8),
            child: const Text(
              '购买套餐、提交工单及邀请好友请在此办理。账号登录与订阅同步请使用 App 原生页面。',
              style: TextStyle(
                color: Color(0xFF704A18),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
