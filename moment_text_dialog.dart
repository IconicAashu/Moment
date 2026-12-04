import 'package:material_ui/material_ui.dart';

/// Displays a single-field text prompt dialog whose [TextEditingController] is
/// owned and disposed by the dialog route's state, preventing premature disposal
/// during route pop/back animations.
Future<String?> showMomentTextDialog(
  BuildContext context, {
  required String title,
  String initialValue = '',
  String? hintText,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _MomentTextDialog(
      title: title,
      initialValue: initialValue,
      hintText: hintText,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
    ),
  );
}

class _MomentTextDialog extends StatefulWidget {
  const _MomentTextDialog({
    required this.title,
    required this.initialValue,
    required this.hintText,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  final String title;
  final String initialValue;
  final String? hintText;
  final String cancelLabel;
  final String confirmLabel;

  @override
  State<_MomentTextDialog> createState() => _MomentTextDialogState();
}

class _MomentTextDialogState extends State<_MomentTextDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: widget.hintText != null
            ? InputDecoration(hintText: widget.hintText)
            : const InputDecoration(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
