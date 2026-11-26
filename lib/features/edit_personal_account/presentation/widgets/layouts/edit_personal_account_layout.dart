import 'package:material_ui/material_ui.dart';
import '../../../../../core/themes/app_theme.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_spaces.dart';
import 'package:test_app/core/constants/app_sizes.dart';
import '../../../../../shared/utils/input_validation.dart';
import 'package:test_app/core/constants/app_borders.dart';
import 'package:test_app/core/constants/app_paddings.dart';
import '../../../../../core/services/data/session_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../../core/data/models/message_result_model.dart';
import 'package:test_app/core/services/domain/i_media_upload_service.dart';
import 'package:test_app/core/presentation/widgets/build_input_field.dart';
import 'package:test_app/features/auth/presentation/mixins/auth_mixin.dart';
import 'package:test_app/core/presentation/widgets/navigation/navigator.dart';
import '../../../../auth/presentation/screens/change_email_and_password_screen.dart';
import 'package:test_app/features/edit_personal_account/data/models/account_model.dart';
import 'package:test_app/features/edit_personal_account/presentation/widgets/layouts/view_image_layout.dart';


class EditPersonalAccountLayout extends StatefulWidget {
  final Future <void> Function({
  required String userId,
  required String userImage,
  required String firstName,
  required String lastName,
  required String userState,
  }) onUpdate;
  final String userId;
  final AccountModel accountModel;
  final MessageResult messageResult;
  final SessionService sessionService;
  final IMediaUploadService mediaUploadService;
  const EditPersonalAccountLayout({
    super.key,
    required this.userId,
    required this.onUpdate,
    required this.accountModel,
    required this.messageResult,
    required this.sessionService,
    required this.mediaUploadService
  });

  @override
  State<EditPersonalAccountLayout> createState() => _EditPersonalAccountLayoutState();
}

class _EditPersonalAccountLayoutState extends State<EditPersonalAccountLayout> with AuthMixin<EditPersonalAccountLayout> {

  final _formKey = GlobalKey<FormState>();

  //controllers
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _stateController;

  //values
  late final String _currentUid;
  static const double _avatarRadius = 100.0;
  static const _sizedBox = SizedBox(height: 16.0);
  late final _imageUrl = widget.accountModel.userImage;

  bool _isPressed = true;
  String _mediaUrl = '';
  String? _image;

  @override
  void initState() {
    super.initState();
    _currentUid = widget.sessionService.currentUid;
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _stateController = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant EditPersonalAccountLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    handleMessageResult(messageResult: widget.messageResult);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildMainContent();
  }

  Widget _buildMainContent() {
    _initializeControllers();
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      scrolledUnderElevation: 0.0,
      title: _buildAppBarTitle(),
      actions: [_buildSaveButton()],
    );
  }

  Widget _buildAppBarTitle() {
    return widget.userId == _currentUid
        ? const Text('Edit Profile')
        : const Text('Friend Profile');
  }

  Widget _buildSaveButton() {
    if (widget.userId != _currentUid) {
      return const SizedBox();
    }

    return IconButton(
      icon: widget.messageResult.isLoading
          ? const CircularProgressIndicator()
          : const Icon(Icons.save),
      onPressed: _isPressed
          ? () => _onSavePressed()
          : null,
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      child: Padding(
        padding: AppPaddings.medium,
        child: Center(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 50.0),
                _buildAvatarSection(),
                _sizedBox,
                _sizedBox,
                _buildFirstNameField(),
                _sizedBox,
                _buildLastNameField(),
                _sizedBox,
                _buildStateField(),
                AppSpaces.vertical_24,
                _buildChangePasswordButton(),
                _sizedBox,
              ],
            ),
          ),
        ),
      ),);
  }

  Widget _buildAvatarSection() {
    return Stack(
      alignment: AlignmentDirectional.bottomEnd,
      children: [
        _buildAvatar(),
        _buildCameraButton(),
      ],
    );
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: _avatarRadius,
      child: GestureDetector(
        onTap: () => _viewImage(context),
        child: CachedNetworkImage(
          imageUrl: _imageUrl ?? '',
          imageBuilder: (context, imageProvider) =>
              CircleAvatar(
                radius: _avatarRadius,
                backgroundImage: imageProvider,
              ),
          placeholder: (context, url) => const CircularProgressIndicator(),
          errorWidget: (context, url, error) =>
              CircleAvatar(
                radius: _avatarRadius,
                backgroundColor: AppTheme.getAdaptiveColor(
                    context, firstColor: AppColors.white,
                    secondColor: AppColors.black),
                child: Icon(
                    Icons.person, color: AppTheme.getAdaptiveColor(context),
                    size: 40.0),
              ),
        ),
      ),
    );
  }

  Widget _buildCameraButton() {
    if (widget.userId != _currentUid) {
      return const SizedBox();
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: 5.0,
        end: 5.0,
      ),
      child: IconButton(
        onPressed: _pickImage,
        icon: const Icon(Icons.camera),
      ),
    );
  }

  Widget _buildFirstNameField() {
    return BuildInputField(
      labelText: 'First Name',
      prefixIcon: const Icon(Icons.person),
      controller: _firstNameController,
      hintText: 'Enter your first name',
      enabled: _isFieldEnabled(),
      validator: (value) =>
          InputValidation.validator(value: value!, text: 'first name'),
    );
  }

  Widget _buildLastNameField() {
    return BuildInputField(
      labelText: 'Last Name',
      prefixIcon: const Icon(Icons.person),
      controller: _lastNameController,
      hintText: 'Enter your last name',
      enabled: _isFieldEnabled(),
      validator: (value) =>
          InputValidation.validator(value: value!, text: 'last name'),
    );
  }

  Widget _buildStateField() {
    return BuildInputField(
      labelText: 'State',
      prefixIcon: const Icon(Icons.info),
      controller: _stateController,
      hintText: 'State',
      enabled: _isFieldEnabled(),
      validator: (value) =>
          InputValidation.validator(value: value!, text: 'state'),
    );
  }

  Widget _buildChangePasswordButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: _changePasswordButtonStyle(),
        onPressed: _navigateToChangePassword,
        child: Text(
          'Change email and password',
          style: TextStyle(
            fontSize: AppSizes.md,
            color: AppTheme.getAdaptiveColor(context),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _initializeControllers() {
    _image = widget.accountModel.userImage ?? '';
    _firstNameController.text = widget.accountModel.userName ?? '';
    _lastNameController.text = widget.accountModel.userName ?? '';
    _stateController.text = widget.accountModel.userState ?? '';
  }

  void _updateLockButton(bool value) {
    setState(() => _isPressed = value);
  }

  Future<void> _onSavePressed() async {
    if (!validateForm(_formKey)) return;
    _updateLockButton(false);
    hideKeyboard(context);
    await widget.onUpdate(
      userId: widget.userId,
      userImage: _mediaUrl,
      firstName: _firstNameController.text,
      lastName: _lastNameController.text,
      userState: _stateController.text,
    ).then((_) {}).whenComplete(() => _updateLockButton(true));
  }

  void _viewImage(BuildContext context) {
    BuildNavigator.build(
      context: context,
      link: ViewImageLayout(userImage: _imageUrl ?? ''),
    );
  }

  Future<void> _pickImage() async {
    final imageFile = await widget.mediaUploadService.pickImage();
    if (imageFile != null) {
      _mediaUrl = await widget.mediaUploadService.checkAndUploadFile(imageFile) ?? '';
    }
  }

  bool _isFieldEnabled() {
    return widget.accountModel.userId == _currentUid;
  }

  void _navigateToChangePassword() {
    BuildNavigator.build(
        context: context,
        link: const ChangeEmailAndPasswordScreen()
    );
  }

  ButtonStyle _changePasswordButtonStyle() {
    return OutlinedButton.styleFrom(
        padding: AppPaddings.verticalSymmetric,
        side: BorderSide(color: AppTheme.getAdaptiveColor(context)),
        shape: const RoundedRectangleBorder(
            borderRadius: AppBorders.borderRadius_50
        )
    );
  }
}