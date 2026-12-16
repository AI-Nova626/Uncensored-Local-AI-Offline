import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../theme/app_colors.dart';
import '../services/local_api_server_service.dart';
import '../widgets/liquid_glass.dart';

class ApiEndpointsScreen extends StatefulWidget {
  const ApiEndpointsScreen({super.key});

  @override
  State<ApiEndpointsScreen> createState() => _ApiEndpointsScreenState();
}

class _ApiEndpointsScreenState extends State<ApiEndpointsScreen> {
  final apiServer = Get.find<LocalApiServerService>();

  bool _testing = false;
  String _testResult = '';

  Future<void> _testEndpoint(String path) async {
    if (!apiServer.isRunning.value) {
      AppNotify.show(
        'Error',
        'API server is not running',
        isError: true,
      );
      return;
    }

    setState(() {
      _testing = true;
      _testResult = 'Fetching...';
    });

    try {
      final url = 'http://127.0.0.1:${apiServer.port.value}$path';
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final jsonStr =
            const JsonEncoder.withIndent('  ').convert(jsonDecode(response.body));
        setState(() {
          _testResult = 'Status: 200 OK\n\n$jsonStr';
        });
      } else {
        setState(() {
          _testResult = 'Error: ${response.statusCode}\n${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _testResult = 'Request failed:\n$e';
      });
    } finally {
      setState(() {
        _testing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Obx(() {
              final isGlass = isLiquidGlassActive();
              final topPad = MediaQuery.of(context).padding.top;
              return GlassSurface(
                blur: true,
                blurSigma: 18,
                margin: isGlass
                    ? EdgeInsets.fromLTRB(12, topPad + 8, 12, 4)
                    : EdgeInsets.only(top: topPad),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                borderRadius:
                    isGlass ? BorderRadius.circular(20) : BorderRadius.zero,
                solidColor: context.bgPanel,
                solidBorderColor: context.borderFaint,
                showShadow: isGlass,
                child: SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: context.text,
                        ),
                        onPressed: () => Get.back(),
                      ),
                      Text(
                        'Sample Endpoints',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: context.text,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            Expanded(
              child: Obx(() {
                final baseUrl = apiServer.baseUrl;
                final running = apiServer.isRunning.value;
                final statusColor = running ? AppColors.green : AppColors.red;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Status Header
                    GlassSurface(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(18),
                      tintColor: statusColor,
                      solidColor: statusColor.withValues(alpha: 0.1),
                      solidBorderColor: statusColor.withValues(alpha: 0.35),
                      showShadow: false,
                      child: Row(
                        children: [
                          Icon(
                            running
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: statusColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Server Status: ${running ? 'Running' : 'Stopped'}',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (running)
                                  Text(
                                    'Base URL: $baseUrl',
                                    style: TextStyle(
                                      color: context.textM,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'How to Access',
                      style: TextStyle(
                        color: context.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'The app runs a local HTTP server compatible with the OpenAI API format. You can point any app, script, or tool (like LangChain or AutoGPT) to this Base URL.',
                      style: TextStyle(
                        color: context.textM,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Endpoints
                    _buildEndpointCard(
                      context: context,
                      method: 'GET',
                      path: '/v1/models',
                      description:
                          'List available models (currently loaded model).',
                      onTest: () => _testEndpoint('/v1/models'),
                    ),
                    const SizedBox(height: 14),

                    _buildEndpointCard(
                      context: context,
                      method: 'POST',
                      path: '/v1/chat/completions',
                      description:
                          'Generate a chat completion. Accepts messages array in standard format.',
                      onTest: null,
                    ),

                    const SizedBox(height: 28),

                    // Test Output Area
                    if (_testResult.isNotEmpty) ...[
                      Text(
                        'Test Output',
                        style: TextStyle(
                          color: context.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GlassSurface(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        borderRadius: BorderRadius.circular(16),
                        solidColor: context.bgPanel,
                        solidBorderColor: context.border,
                        showShadow: false,
                        child: SelectableText(
                          _testResult,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: context.isDark
                                ? AppColors.accentHi
                                : AppColors.accentDim,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEndpointCard({
    required BuildContext context,
    required String method,
    required String path,
    required String description,
    VoidCallback? onTest,
  }) {
    final isGet = method == 'GET';
    final methodColor = isGet ? AppColors.green : AppColors.orange;

    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      solidColor: context.bgPanel,
      solidBorderColor: context.borderFaint,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: methodColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    method,
                    style: TextStyle(
                      color: methodColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    path,
                    style: TextStyle(
                      color: context.text,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onTest != null)
                  GlassButton(
                    onPressed: _testing ? null : onTest,
                    isPrimary: true,
                    borderRadius: BorderRadius.circular(11),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    label: const Text('Test', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              description,
              style: TextStyle(color: context.textM, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
