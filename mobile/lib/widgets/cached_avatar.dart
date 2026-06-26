import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../theme/app_colors.dart';
import 'shimmer_loading.dart';
import '../utils/logger.dart';

class CachedAvatar extends StatefulWidget {
  final String? photoUrl;
  final double radius;
  final IconData fallbackIcon;
  final double? iconSize;
  final Color backgroundColor;

  const CachedAvatar({
    super.key,
    required this.photoUrl,
    required this.radius,
    this.fallbackIcon = Icons.person,
    this.iconSize,
    this.backgroundColor = AppColors.surfaceVariant,
  });

  @override
  State<CachedAvatar> createState() => _CachedAvatarState();
}

class _CachedAvatarState extends State<CachedAvatar> {
  File? _localFile;
  bool _isCheckingLocal = true;

  @override
  void initState() {
    super.initState();
    _checkAndFetchLocalFile();
  }

  @override
  void didUpdateWidget(CachedAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoUrl != widget.photoUrl) {
      _checkAndFetchLocalFile();
    }
  }

  Future<void> _checkAndFetchLocalFile() async {
    if (widget.photoUrl == null || widget.photoUrl!.isEmpty) {
      if (mounted) setState(() => _isCheckingLocal = false);
      return;
    }

    if (widget.photoUrl!.startsWith('file://')) {
      final path = widget.photoUrl!.replaceFirst('file://', '');
      final file = File(path);
      if (await file.exists() && mounted) {
        setState(() {
          _localFile = file;
          _isCheckingLocal = false;
        });
      } else {
        if (mounted) setState(() => _isCheckingLocal = false);
      }
      return;
    }

    // For network URLs, check local document cache
    try {
      if (kIsWeb) {
        if (mounted) setState(() => _isCheckingLocal = false);
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final avatarsDir = Directory('${dir.path}/avatars');
      if (!await avatarsDir.exists()) {
        await avatarsDir.create(recursive: true);
      }

      // Create a safe filename using base64 of the URL
      final fileName = base64Url.encode(utf8.encode(widget.photoUrl!)) + '.jpg';
      final file = File('${avatarsDir.path}/$fileName');

      if (await file.exists()) {
        if (mounted) {
          setState(() {
            _localFile = file;
            _isCheckingLocal = false;
          });
        }
      } else {
        // Doesn't exist locally, show network image immediately while we download it to cache
        if (mounted) setState(() => _isCheckingLocal = false);
        
        // Download in background
        http.get(Uri.parse(widget.photoUrl!)).then((response) async {
          if (response.statusCode == 200) {
            await file.writeAsBytes(response.bodyBytes);
            // We don't setState here because CachedNetworkImage is already showing it, 
            // but next time it will load from file.
          }
        }).catchError((e) {
          appLogger.w('Failed to cache avatar locally: $e');
        });
      }
    } catch (e) {
      appLogger.w('Error checking local avatar cache: $e');
      if (mounted) setState(() => _isCheckingLocal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      child: _buildImage(context),
    );
  }

  Widget? _buildImage(BuildContext context) {
    if (_isCheckingLocal) {
      return _buildShimmer();
    }

    if (widget.photoUrl == null || widget.photoUrl!.isEmpty) {
      return _buildFallback();
    }

    if (_localFile != null) {
      return ClipOval(
        child: Image.file(
          _localFile!,
          width: widget.radius * 2,
          height: widget.radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallback(),
        ),
      );
    }

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: widget.photoUrl!,
        width: widget.radius * 2,
        height: widget.radius * 2,
        fit: BoxFit.cover,
        placeholder: (context, url) => _buildShimmer(),
        errorWidget: (context, url, error) => _buildFallback(),
      ),
    );
  }

  Widget _buildShimmer() {
    return ShimmerTheme(
      child: Container(
        width: widget.radius * 2,
        height: widget.radius * 2,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Icon(
      widget.fallbackIcon,
      color: AppColors.onSurfaceVariant,
      size: widget.iconSize ?? widget.radius,
    );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
