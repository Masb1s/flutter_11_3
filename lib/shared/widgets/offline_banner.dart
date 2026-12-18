import 'package:flutter/material.dart';

class OfflineBanner extends StatelessWidget {
  final DateTime? lastSync;
  final VoidCallback? onRetry;

  const OfflineBanner({super.key, this.lastSync, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.orange.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: Colors.orange.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              lastSync != null
                  ? 'Офлайн. Кеш від ${_formatTime(lastSync!)}'
                  : 'Офлайн-режим',
              style: TextStyle(color: Colors.orange.shade900, fontSize: 13),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Оновити'),
            ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}.'
        '${dt.month.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}