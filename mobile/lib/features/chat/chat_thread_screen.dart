import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../../app/theme.dart';
import 'chat_models.dart';
import 'chat_providers.dart';
import 'chat_socket_service.dart';

class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({this.conversationId, this.jobId, super.key})
    : assert(conversationId != null || jobId != null);

  final String? conversationId;
  final String? jobId;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  ConversationModel? _conversation;
  String? _activeConversationId;
  List<ChatMessageModel> _messages = const [];
  String? _nextCursor;
  String? _token;
  String? _currentUserId;
  String? _error;
  bool _loading = true;
  bool _loadingOlder = false;
  bool _sending = false;
  ChatSocketService? _socket;
  StreamSubscription<ChatMessageModel>? _messageSubscription;
  StreamSubscription<void>? _connectedSubscription;
  StreamSubscription<String>? _socketErrorSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final firebaseUser = await ref.read(firebaseUserProvider.future);
      final token = await firebaseUser?.getIdToken();
      final account = await ref.read(authSessionProvider.future);
      if (token == null || token.isEmpty || account == null) {
        throw const ApiFailure(
          code: 'AUTHENTICATION_REQUIRED',
          statusCode: 401,
        );
      }
      final repository = ref.read(chatRepositoryProvider);
      final conversation = widget.conversationId != null
          ? await repository.conversationById(
              token: token,
              conversationId: widget.conversationId!,
            )
          : await repository.conversationForJob(
              token: token,
              jobId: widget.jobId!,
            );
      if (conversation == null) {
        if (!mounted) return;
        setState(() {
          _token = token;
          _currentUserId = account.id;
          _conversation = null;
          _activeConversationId = null;
          _messages = const [];
          _nextCursor = null;
          _loading = false;
        });
        return;
      }
      final page = await repository.messages(
        token: token,
        conversationId: conversation.id,
      );
      final messages = page.messages.reversed.toList(growable: false);
      if (!mounted) return;
      setState(() {
        _token = token;
        _currentUserId = account.id;
        _conversation = conversation;
        _activeConversationId = conversation.id;
        _messages = messages;
        _nextCursor = page.nextCursor;
        _loading = false;
      });
      _connectSocket(token, conversation.id);
      if (messages.isNotEmpty) {
        await _markRead(messages.last.id);
        _scrollToBottom();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  void _connectSocket(String token, String conversationId) {
    _disposeSocket();
    final socket = ChatSocketService();
    _socket = socket;
    _messageSubscription = socket.messages.listen(_onLiveMessage);
    _connectedSubscription = socket.connected.listen((_) {
      unawaited(_refreshMessages(token, conversationId));
    });
    _socketErrorSubscription = socket.errors.listen((code) {
      if (!mounted) return;
      if (code == 'ACCOUNT_LOCKED' || code == 'AUTHENTICATION_REQUIRED') {
        setState(() => _error = 'Phiên kết nối đã hết hạn. Hãy đăng nhập lại.');
      }
    });
    socket.connect(token: token, conversationId: conversationId);
  }

  Future<void> _refreshMessages(String token, String conversationId) async {
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(token: token, conversationId: conversationId);
      if (!mounted) return;
      final merged = <String, ChatMessageModel>{
        for (final message in _messages) message.id: message,
        for (final message in page.messages) message.id: message,
      }.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      setState(() {
        _messages = merged;
        _nextCursor = page.nextCursor;
      });
      if (merged.isNotEmpty) await _markRead(merged.last.id);
      _scrollToBottom();
    } catch (_) {
      // REST history is retried when the thread is reopened or refreshed.
    }
  }

  void _onLiveMessage(ChatMessageModel message) {
    if (!mounted || message.conversationId != _conversation?.id) return;
    if (_messages.any((item) => item.id == message.id)) return;
    setState(() {
      _messages = [..._messages, message]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    });
    if (message.senderUserId != _currentUserId) {
      unawaited(_markRead(message.id));
    }
    _scrollToBottom();
  }

  Future<void> _markRead(String messageId) async {
    final conversation = _conversation;
    final token = _token;
    if (conversation == null || token == null) return;
    try {
      await ref
          .read(chatRepositoryProvider)
          .markRead(
            token: token,
            conversationId: conversation.id,
            lastReadMessageId: messageId,
          );
    } catch (_) {
      // The next foreground refresh retries the read marker.
    }
  }

  Future<void> _loadOlder() async {
    final conversation = _conversation;
    final token = _token;
    final cursor = _nextCursor;
    if (conversation == null ||
        token == null ||
        cursor == null ||
        _loadingOlder) {
      return;
    }
    setState(() => _loadingOlder = true);
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(
            token: token,
            conversationId: conversation.id,
            cursor: cursor,
          );
      if (!mounted) return;
      final older = page.messages.reversed.toList(growable: false);
      setState(() {
        _messages = [...older, ..._messages];
        _nextCursor = page.nextCursor;
      });
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (_sending || text.isEmpty || _conversation?.isReadOnly == true) return;
    final token = _token;
    if (token == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final repository = ref.read(chatRepositoryProvider);
      final message = _activeConversationId == null
          ? await repository.sendToJob(
              token: token,
              jobId: widget.jobId!,
              text: text,
              idempotencyKey: _newIdempotencyKey(),
            )
          : await repository.sendToConversation(
              token: token,
              conversationId: _activeConversationId!,
              text: text,
              idempotencyKey: _newIdempotencyKey(),
            );
      if (_activeConversationId == null) {
        if (mounted) {
          setState(() => _activeConversationId = message.conversationId);
        }
        final conversation = await repository.conversationById(
          token: token,
          conversationId: message.conversationId,
        );
        if (!mounted) return;
        setState(() => _conversation = conversation);
        _connectSocket(token, conversation.id);
      }
      _appendMessage(message);
      _textController.clear();
      _scrollToBottom();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _appendMessage(ChatMessageModel message) {
    if (!mounted || _messages.any((item) => item.id == message.id)) return;
    setState(() {
      _messages = [..._messages, message]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    });
  }

  String _newIdempotencyKey() {
    const characters = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return List.generate(
      32,
      (_) => characters[random.nextInt(characters.length)],
    ).join();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = _errorMessage(error);
    setState(() => _error = message);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorMessage(Object? error) => error is ApiFailure
      ? error.message
      : 'Không thể tải hoặc gửi tin nhắn. Vui lòng thử lại.';

  void _disposeSocket() {
    unawaited(_messageSubscription?.cancel());
    unawaited(_connectedSubscription?.cancel());
    unawaited(_socketErrorSubscription?.cancel());
    final socket = _socket;
    _socket = null;
    if (socket != null) unawaited(socket.dispose());
  }

  @override
  void dispose() {
    _disposeSocket();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authSessionProvider).asData?.value;
    final title = _conversation == null
        ? 'Tin nhắn nhà tuyển dụng'
        : account?.role == UserRole.candidate
        ? _conversation!.companyName
        : _conversation!.candidateName;
    final readOnly = _conversation?.isReadOnly ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Thông báo',
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Tải lại tin nhắn',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (readOnly)
            const MaterialBanner(
              content: Text('Cuộc trò chuyện đã chuyển sang chế độ chỉ xem.'),
              actions: [SizedBox.shrink()],
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? const _EmptyThread()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    itemCount: _messages.length + (_nextCursor == null ? 0 : 1),
                    itemBuilder: (context, index) {
                      if (_nextCursor != null && index == 0) {
                        return Center(
                          child: TextButton(
                            onPressed: _loadingOlder ? null : _loadOlder,
                            child: Text(
                              _loadingOlder
                                  ? 'Đang tải…'
                                  : 'Tải tin nhắn cũ hơn',
                            ),
                          ),
                        );
                      }
                      final messageIndex =
                          index - (_nextCursor == null ? 0 : 1);
                      final message = _messages[messageIndex];
                      final isMine = message.senderUserId == _currentUserId;
                      return _MessageBubble(message: message, isMine: isMine);
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE4E7EC))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      enabled: !readOnly && !_sending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: readOnly
                            ? 'Chỉ xem lịch sử'
                            : 'Nhập tin nhắn…',
                        filled: true,
                        fillColor: InternGoTheme.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Gửi tin nhắn',
                    onPressed: readOnly || _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyThread extends StatelessWidget {
  const _EmptyThread();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.forum_outlined, size: 44),
          const SizedBox(height: 12),
          Text(
            'Bắt đầu cuộc trò chuyện',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          const Text(
            'Tin nhắn chỉ được tạo khi bạn gửi nội dung đầu tiên.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessageModel message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final local = message.createdAt.toLocal();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? InternGoTheme.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine ? null : Border.all(color: InternGoTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message.text,
                style: TextStyle(
                  color: isMine ? Colors.white : InternGoTheme.text,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isMine
                    ? const Color(0xFFD6E4FF)
                    : InternGoTheme.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
