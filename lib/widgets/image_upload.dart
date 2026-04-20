import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client_provider.dart';
import '../core/config.dart';

/// 相机拍摄上传组件,对齐 uniapp TCamera 的交互。
/// - 仅相机拍摄,不开启相册
/// - 最多 9 张,超过隐藏"+"按钮
/// - 点击缩略图全屏预览
/// - 长按删除(只读模式禁用删除/拍照)
/// - 提交时用 `paths` getter 读取
class ImageUpload extends ConsumerStatefulWidget {
  const ImageUpload({
    super.key,
    this.initial = const [],
    this.disabled = false,
    this.maxCount = 9,
    this.onChanged,
  });

  /// 已有图片的相对路径(逗号分隔的字符串请先 split)
  final List<String> initial;
  final bool disabled;
  final int maxCount;
  final ValueChanged<List<String>>? onChanged;

  @override
  ConsumerState<ImageUpload> createState() => ImageUploadState();
}

class ImageUploadState extends ConsumerState<ImageUpload> {
  late final List<String> _paths = List.of(widget.initial);
  bool _uploading = false;

  List<String> get paths => List.unmodifiable(_paths);

  void _notify() => widget.onChanged?.call(paths);

  String _resolveUrl(String relative) {
    if (relative.startsWith('http://') || relative.startsWith('https://')) {
      return relative;
    }
    final host = AppConfig.host;
    final cleaned = relative.startsWith('/') ? relative.substring(1) : relative;
    return '$host${AppConfig.staticPath}$cleaned';
  }

  Future<void> _pick() async {
    if (widget.disabled || _uploading) return;
    if (_paths.length >= widget.maxCount) return;
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 2000,
      );
      if (file == null) return;
      setState(() => _uploading = true);
      final api = ref.read(apiClientProvider);
      final relative = await api.upload(
        AppConfig.uploadPath,
        File(file.path),
      );
      if (!mounted) return;
      setState(() {
        _paths.add(relative);
        _uploading = false;
      });
      _notify();
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('上传失败: $e')),
      );
    }
  }

  void _preview(int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PreviewPage(
          urls: _paths.map(_resolveUrl).toList(),
          initialIndex: index,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  void _remove(int index) {
    if (widget.disabled) return;
    setState(() => _paths.removeAt(index));
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = !widget.disabled && _paths.length < widget.maxCount;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int i = 0; i < _paths.length; i++)
          GestureDetector(
            onTap: () => _preview(i),
            onLongPress: widget.disabled ? null : () => _confirmRemove(i),
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: const Color(0xFFEFEFEF),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(
                _resolveUrl(_paths[i]),
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => const Icon(
                  Icons.broken_image_outlined,
                  color: Color(0xFFBDBDBD),
                ),
              ),
            ),
          ),
        if (canAdd)
          GestureDetector(
            onTap: _pick,
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFDCDCDC)),
                color: const Color(0xFFFAFAFA),
              ),
              child: _uploading
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_outlined,
                      color: Color(0xFF999999),
                      size: 30,
                    ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmRemove(int i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('删除这张照片？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) _remove(i);
  }
}

class _PreviewPage extends StatefulWidget {
  const _PreviewPage({required this.urls, required this.initialIndex});
  final List<String> urls;
  final int initialIndex;

  @override
  State<_PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<_PreviewPage> {
  late final PageController _pc = PageController(initialPage: widget.initialIndex);
  late int _idx = widget.initialIndex;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_idx + 1} / ${widget.urls.length}'),
      ),
      body: PageView.builder(
        controller: _pc,
        onPageChanged: (i) => setState(() => _idx = i),
        itemCount: widget.urls.length,
        itemBuilder: (ctx, i) => InteractiveViewer(
          child: Center(
            child: Image.network(
              widget.urls[i],
              errorBuilder: (ctx, err, stack) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 60,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 图片列表只读展示(详情页用)
class ImageGalleryReadonly extends StatelessWidget {
  const ImageGalleryReadonly({super.key, required this.paths});
  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    if (paths.isEmpty) {
      return const Text('无', style: TextStyle(color: Color(0xFF999999)));
    }
    return ImageUpload(initial: paths, disabled: true);
  }
}

/// 单值"研判材料"上传:同时支持拍摄照片和上传文件,保留单一相对路径。
/// 与 uniapp 的 uploadFile 行为对齐(覆盖式上传),并额外提供拍照入口。
class MaterialUpload extends ConsumerStatefulWidget {
  const MaterialUpload({
    super.key,
    this.initial = '',
    this.disabled = false,
    this.onChanged,
  });

  final String initial;
  final bool disabled;
  final ValueChanged<String>? onChanged;

  @override
  ConsumerState<MaterialUpload> createState() => MaterialUploadState();
}

class MaterialUploadState extends ConsumerState<MaterialUpload> {
  late String _path = widget.initial;
  bool _uploading = false;

  String get path => _path;

  void _setPath(String v) {
    setState(() => _path = v);
    widget.onChanged?.call(v);
  }

  Future<void> _doUpload(File file) async {
    setState(() => _uploading = true);
    try {
      final api = ref.read(apiClientProvider);
      final relative = await api.upload(AppConfig.uploadPath, file);
      if (!mounted) return;
      _setPath(relative);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('上传失败: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _takePhoto() async {
    if (widget.disabled || _uploading) return;
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 2000,
      );
      if (file == null) return;
      await _doUpload(File(file.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('拍照失败: $e')));
    }
  }

  Future<void> _pickFile() async {
    if (widget.disabled || _uploading) return;
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null || result.files.isEmpty) return;
      final p = result.files.single.path;
      if (p == null) return;
      await _doUpload(File(p));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('选择文件失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_path.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(Icons.insert_drive_file_outlined,
                    size: 16, color: Color(0xFF666666)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _path,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF666666)),
                    softWrap: true,
                  ),
                ),
                if (!widget.disabled)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close,
                        size: 18, color: Color(0xFF999999)),
                    onPressed: () => _setPath(''),
                  ),
              ],
            ),
          ),
        if (!widget.disabled)
          Wrap(
            spacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _uploading ? null : _pickFile,
                icon: const Icon(Icons.upload_file, size: 16),
                label: const Text('上传文件'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2979FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _uploading ? null : _takePhoto,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text('拍摄图片'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2979FF),
                  side: const BorderSide(color: Color(0xFF2979FF)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              if (_uploading)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
