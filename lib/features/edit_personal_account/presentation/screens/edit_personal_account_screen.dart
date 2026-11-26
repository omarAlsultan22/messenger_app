import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service _locator.dart';
import '../cubits/edit_personal_account_cubit.dart';
import '../widgets/layouts/edit_personal_account_layout.dart';
import 'package:test_app/core/services/data/session_service.dart';
import '../../../../core/services/domain/i_media_upload_service.dart';
import '../../../../core/presentation/widgets/states/initial_state.dart';
import '../../../../core/presentation/widgets/states/loading_state.dart';
import 'package:test_app/features/edit_personal_account/presentation/states/edit_personal_account_state.dart';


class EditPersonalAccountScreen extends StatelessWidget {
  final String docId;

  const EditPersonalAccountScreen({
    required this.docId,
    super.key
  });

  static const _defaultInfoText = 'Info';
  static const _defaultInfoIcon = Icons.info;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
        create: (context) =>
        sl<EditPersonalAccountCubit>()
          ..getAccountData(docId: docId),
        child: BlocBuilder<EditPersonalAccountCubit, EditPersonalAccountState>(
            builder: (context, state) {
              final cubit = EditPersonalAccountCubit.get(context);
              return state.when(
                onInitial: () =>
                const InitialStateWidget(
                    text: _defaultInfoText, icon: _defaultInfoIcon),
                onLoading: () => const LoadingStateWidget(),
                onLoaded: (data) =>
                  EditPersonalAccountLayout(
                      onUpdate: ({
                        required String userId,
                        required String userImage,
                        required String firstName,
                        required String lastName,
                        required String userState
                      }) =>
                          cubit.updateAccountData(
                              userId: userId,
                              firstName: firstName,
                              lastName: lastName,
                              userImage: userImage,
                              userState: userState
                          ),
                      userId: docId,
                      accountModel: data.accountModel,
                      messageResult: data.messageResult,
                      sessionService: sl<SessionService>(),
                      mediaUploadService: sl<IMediaUploadService>(),
                  ),
                onError: (error) =>
                    error.buildErrorWidget(
                        onRetry: () => cubit.getAccountData(docId: docId)
                    ),
              );
            }
        )
    );
  }
}