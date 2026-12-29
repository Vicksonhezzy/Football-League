import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/standing.dart';

/// Last-five results as small W / D / L pills.
class FormGuide extends StatelessWidget {
  const FormGuide({super.key, required this.form});

  final List<MatchResult> form;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in form)
          Container(
            width: 16,
            height: 16,
            margin: const EdgeInsets.only(right: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: switch (r) {
                MatchResult.win => scheme.win,
                MatchResult.draw => scheme.draw,
                MatchResult.loss => scheme.loss,
              },
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              switch (r) {
                MatchResult.win => 'W',
                MatchResult.draw => 'D',
                MatchResult.loss => 'L',
              },
              style: TextStyle(
                fontSize: 9,
                height: 1,
                fontWeight: FontWeight.w800,
                color: scheme.surface,
              ),
            ),
          ),
      ],
    );
  }
}
