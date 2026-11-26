import 'package:test_app/features/conversation/presentation/states/conversation_state.dart';
import '../../../../core/presentation/widgets/states/loading_state.dart';
import '../../../../core/services/domain/i_online_status_service.dart';
import '../../../../core/services/domain/i_notification_service.dart';
import '../../../../core/services/domain/i_media_upload_service.dart';
import 'package:test_app/core/services/data/session_service.dart';
import '../../../../core/domain/data_sources/cache_helper.dart';
import '../../../../core/data/models/last_message_model.dart';
import '../widgets/layouts/conversation_layout.dart';
import '../../data/models/conversation_model.dart';
import '../../../../core/di/service _locator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../cubits/conversation_cubit.dart';


class ConversationScreen extends StatelessWidget {
  final LastMessageModel lastMessageModel;

  const ConversationScreen({
    required this.lastMessageModel,
    super.key
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
        create: (context) =>
        sl<ConversationCubit>()
          ..getConversation(
              docId: lastMessageModel.docId,
              senderId: lastMessageModel.userId)
          ..getUserOnlineStatus(lastMessageModel.userId!)
          ..getUserLastSeen(lastMessageModel.userId!)
          ..getUserTypingStatus(lastMessageModel.userId!)
          ..updateUnreadMessages(lastMessageModel.docId),
        child: BlocBuilder<ConversationCubit, ConversationState>(
            builder: (context, state) {
              final cubit = ConversationCubit.get(context);
              return state.when(
                onInitial: () => const SizedBox(),
                onLoading: () => const LoadingStateWidget(),
                onLoaded: (data) =>
                    ConversationLayout(
                      userStatus: data.userStatus,
                      dataModel: data.dataModel,
                      messageResult: data.messageResult,
                      lastMessageModel: lastMessageModel,
                      cacheHelper: sl<CacheHelper>(),
                      sessionService: sl<SessionService>(),
                      mediaUploadService: sl<IMediaUploadService>(),
                      notificationService: sl<INotificationService>(),
                      onlineStatusService: sl<IOnlineStatusService>(),
                      sendMessage: ({
                        required String docId,
                        required String userId,
                        required ConversationModel conversation
                      }) =>
                          cubit.sendMessage(
                              docId: docId,
                              userId: userId,
                              conversation: conversation
                          ),
                      updateTyping: (isTyping) => cubit.updateTyping(isTyping),
                      getOldMessages: cubit.getOldMessages(
                          docId: lastMessageModel.docId),
                      deleteMessages: (messagesIds) =>
                          cubit.deleteMessages(messagesIds: messagesIds,
                              docId: lastMessageModel.docId),
                      clearConversationsList: () =>
                          cubit.clearConversationsList(
                              docId: lastMessageModel.docId),

                    ),
                onError: (error) =>
                    error.buildErrorWidget(
                        onRetry: () =>
                        cubit
                          ..getConversation(
                              docId: lastMessageModel.docId,
                              senderId: lastMessageModel.userId)
                          ..getUserOnlineStatus(lastMessageModel.userId!)
                          ..getUserLastSeen(lastMessageModel.userId!)
                          ..getUserTypingStatus(lastMessageModel.userId!)
                          ..updateUnreadMessages(lastMessageModel.docId)
                    ),
              );
            }
        )
    );
  }
}
