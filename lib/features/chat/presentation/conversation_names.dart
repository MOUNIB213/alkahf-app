import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/media.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';

/// اسم المحادثة: عنوان المجموعة، أو اسم الطرف الآخر كما هو الآن.
String conversationName(WidgetRef ref, CaveStrings s, Conversation c) {
  if (c.isGroup) return c.title;
  final other = c.otherId(ref.read(myIdProvider) ?? '');
  final name = ref.watch(memberProvider(other))?.name ?? '';
  return name.isEmpty ? s.memberFallback : name;
}

class ConversationAvatar extends ConsumerWidget {
  const ConversationAvatar(this.c, {super.key, this.size = 50});
  final Conversation c;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) => c.isGroup
      ? ExcludeSemantics(
          child: CaveAvatar(
            name: c.title,
            image: b64Image(c.avatarB64),
            size: size,
          ),
        )
      : MemberAvatar(
          id: c.otherId(ref.watch(myIdProvider) ?? ''),
          name: '',
          size: size,
        );
}
