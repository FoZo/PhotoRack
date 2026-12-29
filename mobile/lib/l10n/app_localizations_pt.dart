// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get languageName => 'Português';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancelar';

  @override
  String get back => 'Voltar';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get save => 'Salvar';

  @override
  String get delete => 'Excluir';

  @override
  String get create => 'Criar';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get share => 'Compartilhar';

  @override
  String get rename => 'Renomear';

  @override
  String get edit => 'Editar';

  @override
  String get more => 'Mais';

  @override
  String get info => 'Informações';

  @override
  String get done => 'Concluído';

  @override
  String get never => 'Nunca';

  @override
  String get select => 'Selecionar';

  @override
  String get selectAll => 'Selecionar tudo';

  @override
  String get reset => 'Redefinir';

  @override
  String get discard => 'Descartar';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get verify => 'Verificar';

  @override
  String get date => 'Data';

  @override
  String get folder => 'Pasta';

  @override
  String get location => 'Local';

  @override
  String get dimensions => 'Detalhes';

  @override
  String get version => 'Versão';

  @override
  String get admin => 'administrador';

  @override
  String selectedCount(int count) {
    return '$count selecionado(s)';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      many: '$count de itens',
      one: '1 item',
      zero: 'Vazio',
    );
    return '$_temp0';
  }

  @override
  String foldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas',
      many: '$count de pastas',
      one: '$count pasta',
    );
    return '$_temp0';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      many: '$count de dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String get navTimeline => 'Linha do tempo';

  @override
  String get navFolders => 'Pastas';

  @override
  String get navBackup => 'Backup';

  @override
  String get navMore => 'Mais';

  @override
  String get errNetwork =>
      'Não foi possível conectar ao servidor. Verifique sua conexão e o endereço do servidor.';

  @override
  String get errGeneric => 'Algo deu errado.';

  @override
  String get errForbidden => 'Você não tem permissão para fazer isso.';

  @override
  String get errNotFound => 'Não encontrado.';

  @override
  String get errQuota => 'Cota de armazenamento excedida.';

  @override
  String get errUnsupported => 'Este tipo de arquivo não é suportado.';

  @override
  String errTooMany(int seconds) {
    return 'Muitas tentativas. Tente novamente em $seconds s.';
  }

  @override
  String get errIpBlocked =>
      'Este endereço foi bloqueado pelo administrador do servidor.';

  @override
  String get errIpNotAllowed =>
      'Esta conta não pode ser usada a partir deste endereço. Os endereços permitidos são definidos no app web.';

  @override
  String get errCaptcha => 'A verificação ao entrar falhou. Tente novamente.';

  @override
  String get errInvalidName =>
      'Nome inválido. Não use \"/\" nem um ponto no início.';

  @override
  String get errInvalidUrl => 'Digite um endereço de servidor válido.';

  @override
  String get errNoToken => 'O servidor não retornou um token de sessão.';

  @override
  String get errGalleryPermission =>
      'O acesso à galeria de fotos foi negado. Permita-o nas configurações do sistema.';

  @override
  String get galleryLimitedTitle => 'O aplicativo não vê todas as fotos';

  @override
  String get galleryLimitedText =>
      'O Android só lhe dá as fotos que você selecionou, ou nenhuma. Para escolher álbuns e copiar tudo, permita todas as fotos: Permissões > Fotos e vídeos > Permitir tudo.';

  @override
  String get connectToServer => 'Conecte-se ao seu servidor';

  @override
  String get connectHint => 'Digite o endereço do seu servidor PhotoRack.';

  @override
  String get serverUrl => 'Endereço do servidor';

  @override
  String get httpWarning =>
      'Esta conexão não é criptografada (http). Sua senha e suas fotos podem ser interceptadas. Use-a somente em uma rede local confiável.';

  @override
  String get signIn => 'Entrar';

  @override
  String get username => 'Nome de usuário';

  @override
  String get password => 'Senha';

  @override
  String get showPassword => 'Mostrar senha';

  @override
  String get hidePassword => 'Ocultar senha';

  @override
  String get server2faNote =>
      'Este servidor exige autenticação de dois fatores.';

  @override
  String get twoFaTitle => 'Autenticação de dois fatores';

  @override
  String get twoFaLoginHint =>
      'Digite o código de 6 dígitos do seu app autenticador ou um código de recuperação.';

  @override
  String get twoFaCodeOrRecovery => 'Código ou código de recuperação';

  @override
  String get twoFaCode => 'Código de 6 dígitos';

  @override
  String get twoFaRequiredTitle => 'Configure a autenticação de dois fatores';

  @override
  String get twoFaRequiredBody =>
      'O servidor exige autenticação de dois fatores. Configure-a agora para continuar usando o PhotoRack.';

  @override
  String get twoFaSetupIntro =>
      'Confirme sua senha para gerar uma chave secreta para o seu app autenticador.';

  @override
  String get twoFaScanInstructions =>
      'Escaneie o código QR com um app autenticador ou digite a chave secreta manualmente. Depois digite o código de 6 dígitos.';

  @override
  String get twoFaSecretLabel => 'Chave secreta';

  @override
  String get verifyAndEnable => 'Verificar e ativar';

  @override
  String get currentPassword => 'Senha atual';

  @override
  String get recoveryCodesTitle => 'Códigos de recuperação';

  @override
  String get recoveryCodesHint =>
      'Guarde estes códigos em segurança. Cada um pode ser usado uma vez se você perder o acesso ao seu app autenticador. Eles não serão exibidos novamente.';

  @override
  String get recoverySaved => 'Guardei os códigos';

  @override
  String get logout => 'Sair';

  @override
  String get logoutConfirm => 'Sair neste dispositivo?';

  @override
  String get scope => 'Espaço';

  @override
  String get scopeAll => 'Todas as fotos';

  @override
  String get scopePersonal => 'Pessoal';

  @override
  String get scopeShared => 'Compartilhado';

  @override
  String get search => 'Pesquisar';

  @override
  String get timelineEmpty => 'Nenhuma foto ainda';

  @override
  String get timelineEmptyHint =>
      'Envie fotos ou ative o backup para vê-las aqui.';

  @override
  String get fastScroller => 'Rolagem rápida';

  @override
  String yearsAgo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'há $years anos',
      many: 'há $years de anos',
      one: 'há 1 ano',
    );
    return '$_temp0';
  }

  @override
  String get rootFolder => 'Todas as pastas';

  @override
  String get newFolder => 'Nova pasta';

  @override
  String get folderName => 'Nome da pasta';

  @override
  String get noSubfolders => 'Não há subpastas aqui';

  @override
  String get folderEmpty => 'Esta pasta está vazia';

  @override
  String get folderEmptyHint => 'Envie fotos com o botão abaixo.';

  @override
  String get sort => 'Ordenar';

  @override
  String get sortDate => 'Data';

  @override
  String get sortName => 'Nome';

  @override
  String get sortSize => 'Tamanho';

  @override
  String get ascending => 'crescente';

  @override
  String get descending => 'decrescente';

  @override
  String get upload => 'Enviar';

  @override
  String get uploadHere => 'Enviar para cá';

  @override
  String get moveTo => 'Mover para...';

  @override
  String get copyTo => 'Copiar para...';

  @override
  String get moveHere => 'Mover para cá';

  @override
  String get copyHere => 'Copiar para cá';

  @override
  String get shareWithUser => 'Compartilhar com um usuário';

  @override
  String get searchUsers => 'Pesquisar usuários';

  @override
  String get alreadySharedWith => 'Compartilhado com';

  @override
  String get stopSharing => 'Parar de compartilhar';

  @override
  String get permRead => 'Somente leitura';

  @override
  String get permWrite => 'Pode editar';

  @override
  String sharedWith(String name) {
    return 'Compartilhado com $name';
  }

  @override
  String get createLink => 'Criar link público';

  @override
  String get manageLinks => 'Links públicos';

  @override
  String get linkCreated => 'Link criado';

  @override
  String get allowDownload => 'Permitir download';

  @override
  String get linkExpires => 'Expira em';

  @override
  String get linkPasswordOptional => 'Senha (opcional)';

  @override
  String get passwordProtected => 'Protegido por senha';

  @override
  String get noLinks => 'Não há links públicos para esta pasta.';

  @override
  String get downloadZip => 'Baixar como ZIP';

  @override
  String get preparingZip => 'Preparando o arquivo ZIP...';

  @override
  String get downloading => 'Baixando...';

  @override
  String confirmDeleteItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count itens?',
      many: 'Excluir $count de itens?',
      one: 'Excluir 1 item?',
    );
    return '$_temp0';
  }

  @override
  String confirmDeleteOne(String name) {
    return 'Excluir \"$name\"?';
  }

  @override
  String get deleteGoesToTrash =>
      'Os itens são movidos para a lixeira e podem ser restaurados.';

  @override
  String movedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens movidos para a lixeira',
      many: '$count de itens movidos para a lixeira',
      one: '1 item movido para a lixeira',
    );
    return '$_temp0';
  }

  @override
  String movedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens movidos',
      many: '$count de itens movidos',
      one: '1 item movido',
    );
    return '$_temp0';
  }

  @override
  String copiedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens copiados',
      many: '$count de itens copiados',
      one: '1 item copiado',
    );
    return '$_temp0';
  }

  @override
  String someFailed(int count) {
    return '$count com falha';
  }

  @override
  String savedToDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens salvos na sua galeria',
      many: '$count de itens salvos na sua galeria',
      one: '1 item salvo na sua galeria',
    );
    return '$_temp0';
  }

  @override
  String get saveToDevice => 'Salvar no dispositivo';

  @override
  String get favorite => 'Favorito';

  @override
  String get showInFolder => 'Mostrar na pasta';

  @override
  String get editDate => 'Editar data';

  @override
  String get videoFailed =>
      'Não foi possível preparar o vídeo para reprodução.';

  @override
  String get videoWatch1080 => 'Ver em 1080p';

  @override
  String videoProcessing(int percent) {
    return 'Preparando o vídeo... $percent%';
  }

  @override
  String get saveChanges => 'Salvar alterações';

  @override
  String get saveOverwrite => 'Substituir o original';

  @override
  String get saveOverwriteHint => 'O original vai para a lixeira.';

  @override
  String get saveCopy => 'Salvar como cópia';

  @override
  String get saveCopyHint => 'Cria um novo arquivo ao lado do original.';

  @override
  String get saving => 'Salvando...';

  @override
  String get discardChanges => 'Descartar as alterações?';

  @override
  String get rotateLeft => 'Girar para a esquerda';

  @override
  String get rotateRight => 'Girar para a direita';

  @override
  String get flipHorizontal => 'Espelhar horizontalmente';

  @override
  String get flipVertical => 'Espelhar verticalmente';

  @override
  String get toolRotate => 'Girar';

  @override
  String get toolCrop => 'Recortar';

  @override
  String get toolAdjust => 'Ajustar';

  @override
  String get cropFree => 'Livre';

  @override
  String get brightness => 'Brilho';

  @override
  String get contrast => 'Contraste';

  @override
  String get saturation => 'Saturação';

  @override
  String get mute => 'Sem som';

  @override
  String trimLength(String duration) {
    return 'Duração $duration';
  }

  @override
  String get pickMedia => 'Escolher fotos e vídeos';

  @override
  String get allPhotos => 'Todas as fotos';

  @override
  String get noDeviceMedia => 'Nenhuma foto ou vídeo neste dispositivo';

  @override
  String uploadCount(int count) {
    return 'Enviar ($count)';
  }

  @override
  String get uploading => 'Enviando';

  @override
  String get uploadFinished => 'Envio concluído';

  @override
  String uploadingFile(int index, int total) {
    return 'Arquivo $index de $total';
  }

  @override
  String uploadErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      many: '$count de erros',
      one: '1 erro',
    );
    return '$_temp0';
  }

  @override
  String get backupEnable => 'Fazer backup deste dispositivo';

  @override
  String get backupNoAlbums => 'Escolha os álbuns para backup';

  @override
  String backupAlbumsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count álbuns selecionados',
      many: '$count de álbuns selecionados',
      one: '1 álbum selecionado',
      zero: 'Nenhum álbum selecionado',
    );
    return '$_temp0';
  }

  @override
  String get chooseAlbums => 'Álbuns para backup';

  @override
  String get chooseAlbumsHint =>
      'As fotos e os vídeos dos álbuns selecionados são enviados para o seu servidor.';

  @override
  String get backupTotal => 'No dispositivo';

  @override
  String get backupDone => 'Com backup';

  @override
  String get backupRemaining => 'Restantes';

  @override
  String get backupNow => 'Fazer backup agora';

  @override
  String get backupIdle => 'Pronto';

  @override
  String get backupCancelled => 'Backup cancelado';

  @override
  String get backupFinished => 'O backup de tudo foi feito';

  @override
  String backupFinishedErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros',
      many: '$count de erros',
      one: '1 erro',
    );
    return 'Concluído com $_temp0';
  }

  @override
  String backupFailed(String reason) {
    return 'Backup interrompido: $reason';
  }

  @override
  String get backupAlreadyRunning => 'Um backup já está em andamento.';

  @override
  String get backupPhaseScanning => 'Verificando o dispositivo...';

  @override
  String backupPhaseHashing(int done, int total) {
    return 'Preparando arquivos $done / $total';
  }

  @override
  String get backupPhaseChecking => 'Comparando com o servidor...';

  @override
  String backupPhaseUploading(int done, int total) {
    return 'Enviando $done / $total';
  }

  @override
  String backupErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos falharam',
      many: '$count de arquivos falharam',
      one: '1 arquivo falhou',
    );
    return '$_temp0';
  }

  @override
  String get backupSettings => 'Configurações de backup';

  @override
  String get backupWifiOnly => 'Somente com Wi-Fi';

  @override
  String get backupChargingOnly => 'Somente durante o carregamento';

  @override
  String get backupIncludeVideos => 'Incluir vídeos';

  @override
  String get backupBackground => 'Backup em segundo plano';

  @override
  String get backupBackgroundHint =>
      'É executado periodicamente, mesmo com o app fechado. O sistema decide o horário exato.';

  @override
  String get backupBatteryTitle => 'O Android pode interromper o backup';

  @override
  String get backupBatteryText =>
      'Permita que o PhotoRack use a bateria sem restrições, para que o backup continue com a tela desligada e em segundo plano.';

  @override
  String get backupBatterySamsung =>
      'Samsung: abra também Configurações → Bateria → Limites de uso em segundo plano e verifique se o PhotoRack não está em Apps em suspensão ou Apps em suspensão profunda.';

  @override
  String get backupBatteryAllow => 'Permitir';

  @override
  String get backupBatterySettings => 'Configurações do app';

  @override
  String get deviceName => 'Nome do dispositivo';

  @override
  String get backupTarget => 'Pasta no servidor';

  @override
  String get backupFolderName => 'Nome da pasta de backup';

  @override
  String get constraintsNotMet =>
      'As condições para o backup não foram atendidas';

  @override
  String get notOnWifi => 'Você não está conectado ao Wi-Fi.';

  @override
  String get notCharging => 'O dispositivo não está carregando.';

  @override
  String get runAnyway => 'Executar mesmo assim';

  @override
  String get backupNotifTitle => 'Backup do PhotoRack';

  @override
  String get backupNotifChannel => 'Progresso do backup';

  @override
  String backupNotifUploading(int done, int total) {
    return 'Enviados $done de $total';
  }

  @override
  String backupNotifDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup de $count arquivos feito',
      many: 'Backup de $count de arquivos feito',
      one: 'Backup de 1 arquivo feito',
    );
    return '$_temp0';
  }

  @override
  String backupNotifDoneErrors(int count, int errors) {
    return '$count com backup, $errors com falha';
  }

  @override
  String get backupNotifFailed =>
      'Backup interrompido. Ele será tentado novamente mais tarde.';

  @override
  String backupNotifFailedReason(String reason) {
    return 'Backup interrompido: $reason. Será tentado novamente mais tarde.';
  }

  @override
  String get favorites => 'Favoritos';

  @override
  String get favoritesEmpty => 'Nenhum favorito ainda';

  @override
  String get favoritesEmptyHint =>
      'Toque no coração de uma foto ou pasta para adicioná-la aqui.';

  @override
  String get searchFieldHint => 'Nome do arquivo, pasta ou câmera';

  @override
  String get searchHint => 'Pesquise por nome ou escolha um filtro';

  @override
  String get searchNoResults => 'Nada encontrado';

  @override
  String get typeImages => 'Fotos';

  @override
  String get typeVideos => 'Vídeos';

  @override
  String get typeAll => 'Tudo';

  @override
  String get mediaTypeFilter => 'Tipo';

  @override
  String get includeSubfolders => 'Incluir subpastas';

  @override
  String get dateRange => 'Período';

  @override
  String get memories => 'Lembranças';

  @override
  String get memoriesEmpty => 'Nenhuma lembrança hoje';

  @override
  String get memoriesEmptyHint =>
      'Fotos tiradas neste dia em anos anteriores aparecem aqui.';

  @override
  String get sharedWithMe => 'Compartilhado comigo';

  @override
  String get sharedByMe => 'Compartilhado por mim';

  @override
  String get sharedEmpty => 'Nada compartilhado ainda';

  @override
  String get sharedEmptyHint =>
      'Pastas que outras pessoas compartilham com você aparecem aqui.';

  @override
  String get trash => 'Lixeira';

  @override
  String get trashEmpty => 'A lixeira está vazia';

  @override
  String get trashEmptyHint =>
      'Os itens excluídos ficam aqui até serem apagados definitivamente.';

  @override
  String get restore => 'Restaurar';

  @override
  String restoredItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens restaurados',
      many: '$count de itens restaurados',
      one: '1 item restaurado',
    );
    return '$_temp0';
  }

  @override
  String get deleteForever => 'Excluir permanentemente';

  @override
  String get emptyTrash => 'Esvaziar lixeira';

  @override
  String get emptyTrashConfirm =>
      'Excluir permanentemente tudo o que está na lixeira?';

  @override
  String purgeConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir permanentemente $count itens?',
      many: 'Excluir permanentemente $count de itens?',
      one: 'Excluir permanentemente 1 item?',
    );
    return '$_temp0';
  }

  @override
  String get cannotUndo => 'Isso não pode ser desfeito.';

  @override
  String get settings => 'Configurações';

  @override
  String get settingsServer => 'Servidor';

  @override
  String get settingsAccount => 'Conta';

  @override
  String get settingsLibrary => 'Biblioteca';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get settingsStorage => 'Armazenamento';

  @override
  String get changePassword => 'Alterar senha';

  @override
  String get newPassword => 'Nova senha';

  @override
  String get repeatPassword => 'Repita a nova senha';

  @override
  String get passwordMin => 'Pelo menos 10 caracteres';

  @override
  String get passwordsDiffer => 'As senhas não coincidem';

  @override
  String get passwordChanged =>
      'Senha alterada. As outras sessões foram encerradas.';

  @override
  String get twoFaOn => 'Ativada';

  @override
  String get twoFaOff => 'Desativada';

  @override
  String get twoFaEnable => 'Ativar a autenticação de dois fatores';

  @override
  String get twoFaDisable => 'Desativar a autenticação de dois fatores';

  @override
  String get twoFaDisabled => 'Autenticação de dois fatores desativada';

  @override
  String get regenerateRecovery => 'Gerar novos códigos de recuperação';

  @override
  String get sessions => 'Sessões ativas';

  @override
  String get thisDevice => 'Este dispositivo';

  @override
  String get lastSeen => 'Última atividade';

  @override
  String get revoke => 'Encerrar esta sessão';

  @override
  String get visibilityFilter => 'Tipos de arquivo visíveis';

  @override
  String get visibilityHint =>
      'Os arquivos ocultos continuam no servidor e nunca são excluídos. Eles apenas não são listados.';

  @override
  String visibilityCustom(int count) {
    return '$count extensões visíveis';
  }

  @override
  String get presetAll => 'Todos';

  @override
  String get presetOnlyJpeg => 'Somente JPEG';

  @override
  String get presetNoRaw => 'Sem RAW';

  @override
  String get catImages => 'Imagens';

  @override
  String get catRaw => 'Fotos RAW';

  @override
  String get catVideos => 'Vídeos';

  @override
  String extCount(int visible, int total) {
    return '$visible de $total';
  }

  @override
  String get rawPairs => 'Fotos com arquivo RAW';

  @override
  String get rawPairsHint =>
      'Quando um arquivo RAW e um JPEG, HEIC, PNG ou outra imagem têm o mesmo nome na mesma pasta, mostrar:';

  @override
  String get rawPairsJpeg =>
      'A imagem (JPEG, HEIC, ...), com o RAW para baixar';

  @override
  String get rawPairsRaw => 'O arquivo RAW';

  @override
  String get rawPairsBoth => 'Os dois arquivos';

  @override
  String get defaultView => 'Tela inicial';

  @override
  String get language => 'Idioma';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get clearCache => 'Limpar o cache de imagens';

  @override
  String get cacheCleared => 'Cache limpo';

  @override
  String get resetBackupState => 'Redefinir o estado do backup';

  @override
  String get resetBackupStateHint =>
      'Esquece quais arquivos já tiveram backup. Os arquivos que já estão no servidor são detectados de novo, e nada é enviado duas vezes.';

  @override
  String get errBadRequest => 'Solicitação inválida.';

  @override
  String get errUnauthorized =>
      'Sua sessão expirou ou as credenciais estão incorretas.';

  @override
  String get errMfaRequired => 'É necessário um código de dois fatores.';

  @override
  String get errMfaEnrollment =>
      'Configure primeiro a autenticação de dois fatores.';

  @override
  String get errConflict =>
      'Conflito: já existe um item com o mesmo nome ou estado.';

  @override
  String get errTooLarge => 'O arquivo é grande demais.';

  @override
  String get errInternal => 'Erro no servidor. Tente novamente mais tarde.';

  @override
  String get errFacesDisabled =>
      'O reconhecimento facial não está ativado no servidor.';

  @override
  String get rightsTitle => 'Permissões';

  @override
  String get rightRead => 'Ver e baixar';

  @override
  String get rightCreate => 'Adicionar arquivos';

  @override
  String get rightEdit => 'Editar';

  @override
  String get rightMove => 'Mover e renomear';

  @override
  String get rightDelete => 'Excluir';

  @override
  String get rightShare => 'Compartilhar por link';

  @override
  String get presetViewer => 'Leitor';

  @override
  String get presetContributor => 'Colaborador';

  @override
  String get presetEditor => 'Editor';

  @override
  String get presetManager => 'Gerente';

  @override
  String get presetCustom => 'Personalizado';

  @override
  String get traverseOnlyTitle => 'Sem acesso a esta pasta';

  @override
  String get traverseOnlyHint =>
      'Você só pode continuar para as subpastas às quais tem acesso.';

  @override
  String get noRightsHere => 'Você não tem permissão para fazer isso aqui.';

  @override
  String get shareFolderTitle => 'Compartilhar pasta';

  @override
  String get shareWithUserTab => 'Usuário';

  @override
  String get shareWithGroupTab => 'Grupo';

  @override
  String get searchGroups => 'Pesquisar grupos';

  @override
  String get noGroups => 'Nenhum grupo encontrado';

  @override
  String viaGroup(String name) {
    return 'pelo grupo $name';
  }

  @override
  String get shareRightsUpdated => 'Permissões atualizadas';

  @override
  String groupLabel(String name) {
    return 'Grupo: $name';
  }

  @override
  String sharedByOwner(String owner) {
    return 'de $owner';
  }

  @override
  String get albums => 'Álbuns';

  @override
  String get albumsMine => 'Meus';

  @override
  String get albumsShared => 'Compartilhados comigo';

  @override
  String get albumsEmpty => 'Nenhum álbum ainda';

  @override
  String get albumsEmptyHint =>
      'Crie um álbum e adicione fotos de qualquer pasta.';

  @override
  String get newAlbum => 'Novo álbum';

  @override
  String get albumName => 'Nome do álbum';

  @override
  String get albumCreated => 'Álbum criado';

  @override
  String get albumEmpty => 'Este álbum está vazio';

  @override
  String get albumEmptyHint =>
      'Adicione fotos da linha do tempo ou das pastas.';

  @override
  String get addToAlbum => 'Adicionar ao álbum';

  @override
  String get chooseAlbum => 'Escolha um álbum';

  @override
  String addedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens adicionados ao álbum',
      many: '$count de itens adicionados ao álbum',
      one: '1 item adicionado ao álbum',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbum => 'Remover do álbum';

  @override
  String removedFromAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens removidos do álbum',
      many: '$count de itens removidos do álbum',
      one: '1 item removido do álbum',
    );
    return '$_temp0';
  }

  @override
  String get removeFromAlbumConfirm =>
      'Remover do álbum? Os arquivos não são alterados.';

  @override
  String get renameAlbum => 'Renomear álbum';

  @override
  String get deleteAlbum => 'Excluir álbum';

  @override
  String deleteAlbumConfirm(String name) {
    return 'Excluir o álbum \"$name\"? Os arquivos não são alterados.';
  }

  @override
  String get shareAlbum => 'Compartilhar álbum';

  @override
  String get albumPublicLink => 'Link público do álbum';

  @override
  String albumOwnerLabel(String name) {
    return 'Proprietário: $name';
  }

  @override
  String get albumPermView => 'Somente visualização';

  @override
  String get albumPermWrite => 'Pode adicionar e remover';

  @override
  String get inAlbums => 'Em álbuns';

  @override
  String get albumDownload => 'Baixar álbum como ZIP';

  @override
  String get setAsCover => 'Definir como capa';

  @override
  String get coverSet => 'Capa atualizada';

  @override
  String get people => 'Pessoas';

  @override
  String get peopleEmpty => 'Nenhuma pessoa reconhecida ainda';

  @override
  String get peopleEmptyHint =>
      'Os rostos são agrupados automaticamente depois que as fotos são processadas.';

  @override
  String get personUnnamed => 'Sem nome';

  @override
  String get personSimilarTitle => 'Talvez a mesma pessoa';

  @override
  String get personSimilarMerge => 'Mesclar';

  @override
  String get personSimilarNot => 'Não é';

  @override
  String get peopleShowUnnamed => 'Mostrar sem nome';

  @override
  String get peopleNoNamed => 'Ainda não há pessoas com nome';

  @override
  String get peopleNoNamedHint =>
      'Dê nomes às pessoas para vê-las aqui. As outras também foram encontradas: mostre-as com Mostrar sem nome.';

  @override
  String get personSortNewest => 'Mais recentes primeiro';

  @override
  String get personSortOldest => 'Mais antigas primeiro';

  @override
  String get personSortAlbum => 'Por álbum';

  @override
  String get personSortFolder => 'Por pasta';

  @override
  String get personNoAlbum => 'Fora de álbuns';

  @override
  String get personNoFolder => 'Só por álbuns compartilhados';

  @override
  String get personGroupOrder => 'Ordem dos grupos';

  @override
  String get personGroupName => 'Por nome';

  @override
  String get personGroupCount => 'Mais fotos primeiro';

  @override
  String get renamePerson => 'Definir nome';

  @override
  String get personName => 'Nome';

  @override
  String get mergePerson => 'Mesclar com...';

  @override
  String get mergeChoose => 'Escolha uma pessoa para mesclar';

  @override
  String get peopleActionsHint =>
      'Toque em uma pessoa para ver as fotos dela. Toque e segure para nomear, mesclar ou ocultar.';

  @override
  String get mergeDone => 'Pessoas mescladas';

  @override
  String mergeConfirm(String source, String target) {
    return 'Mesclar \"$source\" com \"$target\"?';
  }

  @override
  String get hidePerson => 'Ocultar esta pessoa';

  @override
  String get unhidePerson => 'Mostrar esta pessoa';

  @override
  String get showHiddenPeople => 'Mostrar ocultas';

  @override
  String facesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rostos',
      many: '$count de rostos',
      one: '1 rosto',
    );
    return '$_temp0';
  }

  @override
  String get facesInPhoto => 'Rostos nesta foto';

  @override
  String get assignFace => 'Mudar pessoa';

  @override
  String get assignFaceNew => 'Nova pessoa...';

  @override
  String get unassignFace => 'Remover da pessoa';

  @override
  String get faceUpdated => 'Rosto atualizado';

  @override
  String get noFaces => 'Nenhum rosto detectado';

  @override
  String get choosePerson => 'Escolha uma pessoa';

  @override
  String get places => 'Lugares';

  @override
  String get map => 'Mapa';

  @override
  String get mapEmpty => 'Nenhuma foto com coordenadas GPS';

  @override
  String get placesEmpty => 'Nenhum lugar ainda';

  @override
  String get placesEmptyHint =>
      'Os lugares são obtidos das coordenadas GPS das suas fotos.';

  @override
  String get geonamesAttribution => 'Nomes de lugares: GeoNames (CC BY 4.0)';

  @override
  String get osmAttribution => '© colaboradores do OpenStreetMap';

  @override
  String get openPlaces => 'Navegar por lugar';

  @override
  String mapPhotosHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      many: '$count de fotos',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String placeCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cidades',
      many: '$count de cidades',
      one: '1 cidade',
    );
    return '$_temp0';
  }

  @override
  String get placeLabel => 'Lugar';

  @override
  String get previous => 'Anterior';

  @override
  String get next => 'Próximo';

  @override
  String get zoomIn => 'Ampliar';

  @override
  String get zoomOut => 'Reduzir';

  @override
  String get zoomFit => 'Ajustar à tela';

  @override
  String get slideshowPlay => 'Iniciar apresentação';

  @override
  String get slideshowPause => 'Pausar apresentação';

  @override
  String get slideshowInterval => 'Intervalo da apresentação';

  @override
  String secondsN(int n) {
    return '$n s';
  }

  @override
  String get filmstrip => 'Tira de miniaturas';

  @override
  String get rotated => 'Foto girada';

  @override
  String viewerCounter(int index, int total) {
    return '$index / $total';
  }

  @override
  String get closeInfo => 'Fechar';

  @override
  String get copiedTo => 'Copiado';

  @override
  String get downloadOriginal => 'Baixar original';

  @override
  String get renamedOk => 'Renomeado';

  @override
  String get dateChanged => 'Data alterada';

  @override
  String get viewerHelp =>
      'Setas: navegar. Espaço: apresentação ou pausa. Esc: fechar.';

  @override
  String get zoomYears => 'Anos';

  @override
  String get zoomMonths => 'Meses';

  @override
  String get zoomDays => 'Dias';

  @override
  String get timelineZoom => 'Zoom da linha do tempo';

  @override
  String get updateAvailable => 'Uma nova versão está disponível';

  @override
  String updateBody(String version, String current) {
    return 'A versão $version está pronta para instalar (instalada: $current).';
  }

  @override
  String get updateDownload => 'Baixar e instalar';

  @override
  String get updateLater => 'Mais tarde';

  @override
  String get checkUpdates => 'Verificar atualizações';

  @override
  String get upToDate => 'Você está usando a versão mais recente';

  @override
  String get updateDownloading => 'Baixando a atualização...';

  @override
  String get updateVerifyFailed =>
      'A soma de verificação não confere. A atualização foi rejeitada.';

  @override
  String updateInstallFailed(String reason) {
    return 'Não foi possível iniciar o instalador: $reason';
  }

  @override
  String get updateIosLink => 'Abrir o link para iOS';

  @override
  String get updateUnavailable => 'O servidor não tem nenhum app publicado.';

  @override
  String get appVersionLabel => 'Versão do app';

  @override
  String get updatePermission =>
      'Permita instalações desta fonte e tente novamente.';

  @override
  String moreCount(int count) {
    return 'mais $count';
  }

  @override
  String get selectionNoRights => 'Alguns itens não permitem esta ação.';

  @override
  String get reorderKeyboardHint => 'Use as setas do teclado para navegar.';

  @override
  String get scopeLibrary => 'Biblioteca inteira';

  @override
  String get allUsers => 'Todos os usuários';

  @override
  String get allUsersHint => 'Espaços pessoais de todos';

  @override
  String get privateSpaceBanner =>
      'Você está vendo o espaço pessoal de outro usuário. Este acesso fica no registro de auditoria.';

  @override
  String get settingsPrivacy => 'Privacidade';

  @override
  String get fullAccessInactiveTitle => 'O acesso total está inativo';

  @override
  String get fullAccessInactiveHint =>
      'Sua conta tem acesso total, mas ele só funciona enquanto a autenticação de dois fatores (2FA) estiver ativada. Ative a 2FA para usá-lo.';

  @override
  String get fullAccessYouHave => 'Você tem acesso total';

  @override
  String get fullAccessYouHaveHint =>
      'Você pode ver e alterar os espaços pessoais de todos os usuários. Cada entrada neles fica no registro de auditoria.';

  @override
  String get privacyWhoCanSee => 'Quem pode ver todos os espaços pessoais';

  @override
  String get privacyWhoCanSeeHint =>
      'Estas contas têm acesso total à biblioteca, incluindo os espaços pessoais de todos os usuários.';

  @override
  String get privacyNobody => 'Nenhuma conta assim';

  @override
  String get privacyActive => 'ativo';

  @override
  String get privacyDormant => 'inativo (sem 2FA)';

  @override
  String get backupVaultBlocked =>
      'O backup está pausado: a pasta de backup está dentro de uma pasta bloqueada (cofre). Escolha outra pasta de backup.';

  @override
  String get biometricDisabled => 'Desbloqueio por digital/rosto desativado';

  @override
  String get biometricEnableBody =>
      'Desbloqueie esta pasta com sua digital ou seu rosto neste dispositivo em vez de digitar a senha. A chave fica guardada no hardware seguro deste dispositivo e só é liberada após a autenticação biométrica.';

  @override
  String get biometricEnableFailed =>
      'Não foi possível ativar o desbloqueio biométrico';

  @override
  String get biometricEnableTitle =>
      'Ativar o desbloqueio por digital/rosto neste dispositivo?';

  @override
  String get biometricEnabled => 'Desbloqueio por digital/rosto ativado';

  @override
  String get biometricEnabledOnDevice => 'Ativado neste dispositivo';

  @override
  String get biometricFailed => 'O desbloqueio biométrico falhou. Use a senha.';

  @override
  String get biometricInvalidated =>
      'Seus dados biométricos mudaram, então a chave guardada foi invalidada. Desbloqueie com a senha; depois você pode ativar o desbloqueio biométrico de novo.';

  @override
  String get biometricLockedOut => 'Muitas tentativas com falha. Use a senha.';

  @override
  String get biometricOffHint =>
      'Desbloquear com digital ou rosto neste dispositivo';

  @override
  String biometricPromptTitle(String name) {
    return 'Desbloquear $name';
  }

  @override
  String get biometricRevoked =>
      'Este dispositivo foi removido da pasta no servidor. Desbloqueie com a senha.';

  @override
  String get biometricUnlock => 'Desbloqueio por digital / rosto';

  @override
  String get compactLayout => 'Layout compacto';

  @override
  String get compactLayoutHint =>
      'Espaços menores e listas e barras do app mais densas';

  @override
  String confirmDeleteSelection(String summary) {
    return 'Mover $summary para a lixeira?';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      many: 'há $count de dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count horas',
      many: 'há $count de horas',
      one: 'há 1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count minutos',
      many: 'há $count de minutos',
      one: 'há 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Agora mesmo';

  @override
  String get deletePermanently => 'Excluir permanentemente';

  @override
  String get dontAskAgain => 'Não perguntar novamente';

  @override
  String get enable => 'Ativar';

  @override
  String get notNow => 'Agora não';

  @override
  String get encryptNow => 'Criptografar agora';

  @override
  String get errUseVaultApi =>
      'Esta é uma pasta bloqueada; abra-a pela lista de pastas.';

  @override
  String get errVaultBadSecret => 'Senha ou chave de recuperação incorreta.';

  @override
  String get errVaultBusy =>
      'A pasta está sendo criptografada ou descriptografada. Tente novamente quando terminar.';

  @override
  String get errVaultLocked =>
      'A pasta está bloqueada. Desbloqueie-a primeiro.';

  @override
  String foldersAndItems(String folders, String items) {
    return '$folders e $items';
  }

  @override
  String foldersN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas',
      many: '$count de pastas',
      one: '1 pasta',
    );
    return '$_temp0';
  }

  @override
  String itemsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      many: '$count de itens',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    return 'Importar ($count)';
  }

  @override
  String get lastUsed => 'Último uso';

  @override
  String get leavesVaultTitle => 'Isto sai da pasta bloqueada';

  @override
  String leavesVaultBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos descriptografadas serão gravadas',
      many: '$count de fotos descriptografadas serão gravadas',
      one: 'A foto descriptografada será gravada',
    );
    return '$_temp0 fora da pasta bloqueada e não estarão mais protegidas por ela.';
  }

  @override
  String get lockBgImmediately => 'Imediatamente';

  @override
  String get lockBgOneMinute => 'Após 1 minuto';

  @override
  String get lockBgServer => 'Seguir o tempo limite do servidor';

  @override
  String get lockOnBackground => 'Bloquear quando o app for para segundo plano';

  @override
  String get lockThisFolder => 'Bloquear esta pasta';

  @override
  String lockFolderTitle(String name) {
    return 'Bloquear \"$name\"';
  }

  @override
  String get lockFolderIntro =>
      'A pasta vira um cofre: o conteúdo é criptografado no servidor e só você pode abri-la.';

  @override
  String get lockConseq1 =>
      'As fotos dela somem da linha do tempo, da pesquisa, do mapa, dos lugares, das pessoas, das lembranças e dos favoritos.';

  @override
  String get lockConseq2 =>
      'Ela não pode ser compartilhada, ter links nem ser adicionada a álbuns. Primeiro é preciso remover os compartilhamentos e links existentes.';

  @override
  String get lockConseq3 =>
      'Administradores e usuários com acesso total não podem abri-la.';

  @override
  String get lockConseq4 =>
      'Se você perder a senha e também a chave de recuperação, o conteúdo não poderá ser recuperado.';

  @override
  String get lockConseq5 =>
      'O conteúdo existente é criptografado em segundo plano; a pasta fica somente leitura até isso terminar.';

  @override
  String minutesN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      many: '$count de minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get passwordsDontMatch => 'As senhas não coincidem';

  @override
  String get recoveryKey => 'Chave de recuperação';

  @override
  String get recoveryKeyExplain =>
      'Esta chave de recuperação desbloqueia a pasta se você esquecer a senha. Ela é exibida só uma vez. Guarde-a em um lugar seguro, fora deste celular.';

  @override
  String recoveryKeyFileHeader(String name) {
    return 'Chave de recuperação do PhotoRack para \"$name\"';
  }

  @override
  String get recoveryKeySavedConfirm => 'Guardei a chave de recuperação';

  @override
  String get recoveryKeyTitle => 'Chave de recuperação';

  @override
  String get required => 'Obrigatório';

  @override
  String get revokeAccess => 'Revogar';

  @override
  String get revokeOthersAction => 'Encerrar todas as outras sessões';

  @override
  String get revokeOthersBody =>
      'Todos os outros dispositivos e navegadores conectados à sua conta terão que entrar novamente.';

  @override
  String get revokeOthersTitle => 'Encerrar todas as outras sessões?';

  @override
  String revokedOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessões encerradas',
      many: '$count de sessões encerradas',
      one: '1 sessão encerrada',
      zero: 'Nenhuma outra sessão estava ativa',
    );
    return '$_temp0';
  }

  @override
  String get runInBackground => 'Executar em segundo plano';

  @override
  String get saveFile => 'Salvar arquivo';

  @override
  String get sessionApiClient => 'Cliente de API';

  @override
  String get sessionApp => 'App PhotoRack';

  @override
  String sessionAppOn(String device) {
    return 'App PhotoRack em $device';
  }

  @override
  String sessionBrowserOn(String browser, String os) {
    return '$browser em $os';
  }

  @override
  String get sessionWeb => 'Navegador web';

  @override
  String get strengthEmpty => 'Digite uma senha';

  @override
  String get strengthWeak => 'Fraca';

  @override
  String get strengthFair => 'Razoável';

  @override
  String get strengthGood => 'Boa';

  @override
  String get strengthStrong => 'Forte';

  @override
  String get unlock => 'Desbloquear';

  @override
  String unlockTitle(String name) {
    return 'Desbloquear \"$name\"';
  }

  @override
  String get unlockWithBiometrics => 'Usar digital / rosto';

  @override
  String get usePassword => 'Usar senha';

  @override
  String get useRecoveryKey => 'Usar chave de recuperação';

  @override
  String get vaultAutoLock => 'Bloqueio automático';

  @override
  String get vaultAutoLockHint => 'Bloqueia após este tempo de inatividade';

  @override
  String vaultAutoLockIn(String time) {
    return 'Bloqueio automático em $time';
  }

  @override
  String get vaultChangePassword => 'Alterar senha';

  @override
  String get vaultCreating => 'Bloqueando a pasta...';

  @override
  String get vaultCurrentPassword => 'Senha atual';

  @override
  String get vaultDecryptAction => 'Descriptografar';

  @override
  String get vaultDecryptBody =>
      'Todo o conteúdo é descriptografado e a pasta volta a ser uma pasta normal. Ela ficará visível de novo para as pessoas com quem está compartilhada e para a indexação.';

  @override
  String get vaultDecryptHint => 'Transformá-la de novo em uma pasta normal';

  @override
  String get vaultDecryptTitle =>
      'Descriptografar e desbloquear a pasta permanentemente';

  @override
  String get vaultDecrypted => 'A pasta voltou a ser uma pasta normal';

  @override
  String get vaultDecrypting => 'Descriptografando...';

  @override
  String get vaultDeleteConfirmBody =>
      'Os itens excluídos de uma pasta bloqueada NÃO vão para a lixeira. Isso não pode ser desfeito.';

  @override
  String vaultDeleteConfirmTitle(String summary) {
    return 'Excluir permanentemente $summary?';
  }

  @override
  String vaultDeleteFinalBody(String name) {
    return '\"$name\" e TODO o seu conteúdo serão destruídos. Não há lixeira nem volta.';
  }

  @override
  String get vaultDeleteFinalTitle => 'Excluir a pasta bloqueada para sempre?';

  @override
  String get vaultDeleteHint => 'Destrói a pasta e tudo o que há nela';

  @override
  String get vaultDeleteNameMismatch => 'O nome não confere';

  @override
  String get vaultDeleteTitle => 'Excluir permanentemente';

  @override
  String vaultDeleteTypeName(String name) {
    return 'Digite \"$name\" para confirmar';
  }

  @override
  String vaultDeleted(String summary) {
    return '$summary excluído(s) permanentemente';
  }

  @override
  String get vaultDeletedForever => 'A pasta bloqueada foi excluída';

  @override
  String get vaultDevices => 'Dispositivos com desbloqueio biométrico';

  @override
  String get vaultEmpty => 'Esta pasta bloqueada está vazia';

  @override
  String get vaultEmptyHint => 'Envie fotos ou importe-as da sua biblioteca.';

  @override
  String get vaultEncrypting => 'Criptografando...';

  @override
  String vaultExportBody(String summary, String dest) {
    return '$summary será(ão) descriptografado(s) em $dest e não estarão mais protegidos.';
  }

  @override
  String get vaultExportCopy => 'Copiar para fora';

  @override
  String get vaultExportHere => 'Exportar para cá';

  @override
  String get vaultExportMove => 'Mover para fora';

  @override
  String get vaultExportOut => 'Exportar para a biblioteca...';

  @override
  String get vaultExportTo => 'Exportar para a pasta';

  @override
  String get vaultExportToDevice => 'Salvar na galeria do dispositivo';

  @override
  String vaultExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens exportados',
      many: '$count de itens exportados',
      one: '1 item exportado',
    );
    return '$_temp0';
  }

  @override
  String get vaultExporting => 'Exportando...';

  @override
  String get vaultImportCopy => 'Copiar (manter o original)';

  @override
  String get vaultImportCopyHint =>
      'O original não criptografado continua na biblioteca';

  @override
  String get vaultImportFromLibrary => 'Importar da biblioteca';

  @override
  String get vaultImportMove => 'Mover (recomendado)';

  @override
  String get vaultImportMoveHint => 'O original é removido da biblioteca';

  @override
  String vaultImportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importar $count itens',
      many: 'Importar $count de itens',
      one: 'Importar 1 item',
    );
    return '$_temp0';
  }

  @override
  String vaultImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens importados',
      many: '$count de itens importados',
      one: '1 item importado',
    );
    return '$_temp0';
  }

  @override
  String get vaultImporting => 'Importando...';

  @override
  String get vaultJobFailed => 'A operação falhou';

  @override
  String get vaultLockFolderAction => 'Bloquear pasta';

  @override
  String get vaultLockNow => 'Bloquear agora';

  @override
  String get vaultLocked => 'Bloqueada';

  @override
  String get vaultUnlocked => 'Desbloqueada';

  @override
  String get vaultNewPassword => 'Nova senha';

  @override
  String get vaultNoDevices => 'Nenhum dispositivo registrado';

  @override
  String get vaultOwnerOnly =>
      'Só o proprietário pode abrir esta pasta bloqueada';

  @override
  String get vaultPassword => 'Senha';

  @override
  String get vaultPasswordChanged => 'Senha alterada';

  @override
  String get vaultPasswordConfirm => 'Confirmar senha';

  @override
  String vaultPasswordHint(int min) {
    return 'Escolha uma senha forte com pelo menos $min caracteres. Você vai precisar dela para abrir a pasta.';
  }

  @override
  String vaultPlaintextFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos não criptografados foram encontrados nesta pasta',
      many:
          '$count de arquivos não criptografados foram encontrados nesta pasta',
      one: '1 arquivo não criptografado foi encontrado nesta pasta',
    );
    return '$_temp0';
  }

  @override
  String get vaultReadOnlyDuringJob =>
      'A pasta fica somente leitura até isso terminar.';

  @override
  String get vaultRevokeDeviceBody =>
      'Este dispositivo não poderá mais desbloquear a pasta com biometria.';

  @override
  String vaultRevokeDeviceTitle(String name) {
    return 'Revogar \"$name\"?';
  }

  @override
  String get vaultRootName => 'Pasta bloqueada';

  @override
  String get vaultRotateKey => 'Renovar chave de recuperação';

  @override
  String get vaultRotateKeyAction => 'Criar nova chave';

  @override
  String get vaultRotateKeyHint =>
      'A chave de recuperação antiga deixa de funcionar';

  @override
  String get vaultSetPassword => 'Definir uma senha';

  @override
  String get vaultSettings => 'Configurações da pasta bloqueada';

  @override
  String get errInsufficientStorage =>
      'O servidor está sem espaço de armazenamento. Libere espaço no servidor e tente novamente.';

  @override
  String get errVaultCorrupt =>
      'Esta pasta está danificada e não pode ser lida. Fale com o administrador.';

  @override
  String get vaultPasswordNeededTitle =>
      'Digite a senha da pasta para continuar';

  @override
  String get mapTruncated =>
      'Somente os 50.000 lugares mais recentes são exibidos';

  @override
  String get addToFavorites => 'Adicionar aos favoritos';

  @override
  String get removeFromFavorites => 'Remover dos favoritos';

  @override
  String get favoritesFolders => 'Pastas';

  @override
  String get favoritesCardHint => 'Fotos, vídeos e pastas que você marcou';

  @override
  String get linkedFolders => 'Pastas vinculadas';

  @override
  String get folderMissing => 'Ausente';

  @override
  String get folderMissingHint => 'Esta pasta não existe mais.';

  @override
  String get removeLink => 'Remover vínculo';

  @override
  String get removeLinkConfirm =>
      'A pasta continua onde está; só o vínculo com este álbum é removido. As fotos adicionadas individualmente continuam no álbum.';

  @override
  String get linkRemoved => 'Vínculo removido';

  @override
  String get albumFolderModeTitle => 'Como adicionar as pastas';

  @override
  String get albumFolderLink =>
      'Vincular a pasta (novas fotos aparecem automaticamente)';

  @override
  String get albumFolderSnapshot => 'Somente as fotos atuais';

  @override
  String get albumIncludeSubfolders => 'Incluir subpastas';

  @override
  String folderLinkedToAlbum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas vinculadas ao álbum',
      many: '$count de pastas vinculadas ao álbum',
      one: '1 pasta vinculada ao álbum',
    );
    return '$_temp0';
  }

  @override
  String get favoritesAddedFolders => 'Adicionado aos favoritos';

  @override
  String get favoritesRemovedFolders => 'Removido dos favoritos';

  @override
  String get favoritesFoldersEmptyHint =>
      'Toque no coração de uma foto ou pasta para adicioná-la aqui.';

  @override
  String serverTooOldWarning(String version, String min) {
    return 'Este servidor usa o PhotoRack $version, mais antigo que a versão $min de que este app precisa. Alguns recursos podem não funcionar. Peça ao administrador para atualizar o servidor.';
  }

  @override
  String get serverApiNewerWarning =>
      'Este servidor usa uma API mais nova do que este app entende. Atualize o app.';

  @override
  String get storageUnavailableWarning =>
      'O servidor não consegue acessar a biblioteca de fotos no momento. A navegação pode falhar e nada pode ser alterado até que um administrador resolva o problema.';

  @override
  String get serverBuildLabel => 'Versão do servidor';

  @override
  String get folderCoverMenu => 'Usar como capa da pasta';

  @override
  String get folderCoverTitle => 'Usar como capa da pasta';

  @override
  String get folderCoverHint =>
      'Escolha a pasta que esta foto deve representar. Qualquer pasta do mesmo ramo pode usá-la, até o topo do espaço.';

  @override
  String get folderCoverCurrent => 'atual';

  @override
  String get folderCoverNone =>
      'Você não pode alterar a capa de nenhuma pasta deste ramo.';

  @override
  String folderCoverSet(String name) {
    return 'Esta foto agora é a capa de \"$name\"';
  }

  @override
  String get folderCoverReset => 'Usar capa automática';

  @override
  String folderCoverResetDone(String name) {
    return '\"$name\" voltou a usar a capa automática';
  }

  @override
  String get findAlbum => 'Encontrar um álbum';

  @override
  String get backupCameraHint =>
      'Fotos e vídeos feitos com a câmera (recomendado)';

  @override
  String get backupAllPhotosHint =>
      'Tudo o que está no celular: também capturas de tela, imagens do Viber, WhatsApp e outros apps, e downloads';

  @override
  String backupRunSummary(int uploaded, int already) {
    return 'Enviadas: $uploaded · Já no servidor: $already';
  }

  @override
  String backupLargeTitle(int count) {
    return 'Enviar $count arquivos?';
  }

  @override
  String backupLargeBody(int send, int placed) {
    return '$send fotos e vídeos deste celular não estão no servidor e serão enviados. Outros $placed já estão no servidor; serão apenas colocados na pasta de backup, sem envio.\n\nSe você já copiou estas fotos para o servidor de outra forma, cancele e confira se a cópia está na biblioteca.';
  }

  @override
  String get backupLargeGo => 'Enviar';

  @override
  String get backupTargetPick => 'Pasta de backup';

  @override
  String get backupTargetHere => 'Fazer backup aqui';

  @override
  String get backupTargetPersonalOnly =>
      'Escolha uma pasta do seu espaço pessoal';

  @override
  String get backupLayout => 'Subpastas';

  @override
  String get backupLayoutYearMonth => 'Ano e mês (2024/05)';

  @override
  String get backupLayoutYear => 'Ano (2024)';

  @override
  String get backupLayoutNone => 'Nenhuma, tudo em uma pasta';

  @override
  String get backupLayoutHint =>
      'Vale para novos envios; os arquivos que já têm backup ficam onde estão.';

  @override
  String get viewerShowTools => 'Mostrar ferramentas';

  @override
  String get viewerOpenRaw => 'Abrir o arquivo RAW';

  @override
  String get viewerBackFromRaw => 'Voltar para a foto';

  @override
  String get viewerHideTools => 'Ocultar ferramentas';

  @override
  String get accountsTitle => 'Servidores e contas';

  @override
  String get accountAdd => 'Adicionar um servidor ou uma conta';

  @override
  String get accountSignedOut => 'Sessão encerrada: toque para entrar';

  @override
  String get accountBackupHere => 'O backup do celular vai para cá';

  @override
  String get accountRemove => 'Remover deste celular';

  @override
  String accountRemoveConfirm(String name, String url) {
    return 'Remover $name ($url) deste celular? Você sairá da conta e o registro do que este celular enviou para lá será esquecido. Nada é excluído no servidor.';
  }

  @override
  String get accountSignInThere => 'Entrar lá';

  @override
  String get changeAddress => 'Alterar endereço';

  @override
  String get changeAddressHint =>
      'O novo endereço deste servidor, por exemplo após uma mudança de domínio. O login, o backup e as configurações são mantidos.';

  @override
  String get addressChanged => 'Endereço alterado';

  @override
  String get addressUnreachable =>
      'Nenhum servidor PhotoRack responde neste endereço.';

  @override
  String get addressOtherServer =>
      'Este endereço leva a outro servidor PhotoRack. Você pode adicioná-lo como outra conta.';

  @override
  String get addressCannotVerify =>
      'Não é possível verificar se é o mesmo servidor (é preciso PhotoRack 1.6.0 ou mais recente e o endereço antigo ainda precisa responder). Em vez disso, você pode entrar no novo endereço.';

  @override
  String get backupServer => 'Backup para';

  @override
  String get backupServerPick => 'Qual servidor recebe o backup do celular?';

  @override
  String backupTargetOtherAccount(String name) {
    return 'Definido em $name: mude para essa conta para alterar';
  }

  @override
  String get personUsePhoto => 'Usar como foto da pessoa';

  @override
  String get personPhotoSet => 'Foto definida';

  @override
  String get peopleMergeChoose =>
      'Escolha a pessoa a manter. As outras serão mescladas nela.';

  @override
  String get peopleMergeInto => 'Mesclar com outra pessoa';

  @override
  String get peopleMergeSelected => 'Mesclar selecionadas';

  @override
  String get peopleSelect => 'Selecionar';

  @override
  String personNameSuggestedBy(String by, String name) {
    return '$by chama esta pessoa de $name';
  }

  @override
  String get personNameUse => 'Usar o nome';

  @override
  String get inboxTitle => 'Notificações';

  @override
  String get inboxEmpty => 'Nenhuma notificação.';

  @override
  String get inboxMarkAll => 'Marcar todas como lidas';

  @override
  String get inboxClear => 'Limpar';

  @override
  String inboxShare(String by, String name) {
    return '$by compartilhou a pasta $name com você';
  }

  @override
  String inboxAlbumShare(String by, String name) {
    return '$by compartilhou o álbum $name com você';
  }

  @override
  String get inboxNewPeople => 'Novas pessoas foram encontradas nas suas fotos';

  @override
  String inboxSharedAdd(String by, String name) {
    return '$by adicionou fotos em $name';
  }

  @override
  String inboxLinkOpened(String name) {
    return 'Seu link $name foi aberto';
  }

  @override
  String get twoStepChoose => 'Como quer receber os códigos?';

  @override
  String get twoStepApp => 'App autenticador';

  @override
  String get twoStepAppHint =>
      'Um código de um app como Aegis ou Google Authenticator. O mais seguro; necessário para o acesso total.';

  @override
  String get twoStepEmail => 'E-mail';

  @override
  String get twoStepEmailHint => 'Um código é enviado por e-mail a cada login.';

  @override
  String get twoStepEmailIntro =>
      'A cada login, um código de 6 dígitos será enviado para este endereço.';

  @override
  String get twoStepAddress => 'Endereço de e-mail';

  @override
  String get twoStepSendCode => 'Enviar um código';

  @override
  String twoStepSent(String addr) {
    return 'Enviamos um código para $addr.';
  }

  @override
  String get twoStepSendAgain => 'Enviar novamente';

  @override
  String twoStepLoginHint(String addr) {
    return 'Enviamos um código de 6 dígitos para $addr. Digite-o aqui, ou um código de recuperação.';
  }

  @override
  String get twoStepMailWait =>
      'Um código foi enviado há pouco: verifique seu e-mail (e a pasta de spam).';

  @override
  String get twoStepMailFailed =>
      'Não foi possível enviar o código por e-mail. Tente novamente em instantes ou use um código de recuperação.';

  @override
  String twoStepOnEmail(String addr) {
    return 'A verificação em duas etapas está ativada: os códigos são enviados para $addr.';
  }

  @override
  String get twoStepFullNeedsApp =>
      'O acesso total exige o app autenticador: códigos por e-mail não bastam. Desative a verificação em duas etapas e ative-a de novo com o app.';

  @override
  String get vaultLockOnLeave => 'Ao sair (pergunta sempre)';

  @override
  String get vaultLocksOnLeave => 'Bloqueia ao sair';

  @override
  String get vaultPinTitle => 'PIN ou padrão';

  @override
  String get vaultPinOffHint =>
      'Abrir esta pasta bloqueada com PIN ou padrão próprio neste dispositivo';

  @override
  String get vaultPinOnPin => 'Ativado: PIN neste dispositivo';

  @override
  String get vaultPinOnPattern => 'Ativado: padrão neste dispositivo';

  @override
  String get vaultPinKindPin => 'PIN';

  @override
  String get vaultPinKindPattern => 'Padrão';

  @override
  String get vaultPinEnter => 'Digite um PIN (pelo menos 4 dígitos)';

  @override
  String get vaultPinRepeat => 'Digite o PIN novamente';

  @override
  String get vaultPatternDraw => 'Desenhe um padrão (pelo menos 4 pontos)';

  @override
  String get vaultPatternRepeat => 'Desenhe o padrão novamente';

  @override
  String get vaultPinMismatch => 'Não coincidem. Tente novamente.';

  @override
  String get vaultPatternTooShort => 'Ligue pelo menos 4 pontos.';

  @override
  String get vaultPinSetupHint =>
      'Só para esta pasta bloqueada neste dispositivo. Após 5 tentativas erradas é removido e a senha é necessária.';

  @override
  String get vaultPinEnabled => 'Desbloqueio por PIN ativado';

  @override
  String get vaultPinDisabled => 'Desbloqueio por PIN desativado';

  @override
  String vaultPinWrong(int n) {
    return 'Errado. Tentativas restantes: $n';
  }

  @override
  String get vaultPinRemoved =>
      'Muitas tentativas erradas: desbloqueie com a senha e defina o PIN novamente.';

  @override
  String get vaultUsePin => 'Usar PIN';

  @override
  String get vaultUsePattern => 'Usar padrão';

  @override
  String get vaultPinUnlockHint => 'Digite o PIN';

  @override
  String get vaultPatternUnlockHint => 'Desenhe o padrão';

  @override
  String get castToTv => 'Transmitir para a TV';

  @override
  String get castChooseTv => 'Escolha uma TV';

  @override
  String get castSearching => 'Procurando TVs…';

  @override
  String get castNoneFound =>
      'Nenhuma TV encontrada ainda. Verifique se ela está ligada, na mesma rede Wi-Fi do telefone e se não há VPN ativa.';

  @override
  String get castUnavailable =>
      'Não foi possível iniciar a transmissão. Verifique se o Google Play Services está instalado e atualizado.';

  @override
  String castShowingOn(String name) {
    return 'Exibindo em $name';
  }

  @override
  String get castStop => 'Parar transmissão';

  @override
  String get castPreparing => 'Preparando o vídeo para a TV…';

  @override
  String get castUnsupported => 'Este arquivo não pode ser exibido na TV';

  @override
  String get castFailed => 'Não foi possível enviar para a TV';

  @override
  String get castConnectFailed => 'Não foi possível conectar à TV';

  @override
  String get castPlay => 'Reproduzir';

  @override
  String get castPause => 'Pausar';

  @override
  String get castBack10 => 'Recuar 10 segundos';

  @override
  String get castForward10 => 'Avançar 10 segundos';

  @override
  String inboxBackupFailed(String name) {
    return 'A cópia de segurança $name falhou';
  }

  @override
  String get themeColors => 'Cores';

  @override
  String get themeHint =>
      'As cores pertencem à sua conta: são iguais em todos os navegadores e na aplicação. O resto ajusta-se a elas para que tudo continue legível. A vista de uma foto continua escura.';

  @override
  String get loginPicMenu => 'Usar na página de entrada';

  @override
  String get loginPicConfirm =>
      'Todos os que abrirem a página de entrada verão esta foto, mesmo sem conta.';

  @override
  String get loginPicSet => 'A imagem está na página de entrada';

  @override
  String get themeOwnAccent => 'Cor principal própria';

  @override
  String get themeOwnBgLight => 'Fundo no modo claro';

  @override
  String get themeOwnBgDark => 'Fundo no modo escuro';

  @override
  String get themeNameGreen => 'Verde';

  @override
  String get themeNameOcean => 'Oceano';

  @override
  String get themeNameViolet => 'Violeta';

  @override
  String get themeNameRose => 'Rosa';

  @override
  String get themeNameTerracotta => 'Terracota';

  @override
  String get themeNameGold => 'Ouro';

  @override
  String get themeNameGraphite => 'Grafite';

  @override
  String get colorHue => 'Matiz';

  @override
  String get colorSaturation => 'Saturação';

  @override
  String get colorLightness => 'Luminosidade';

  @override
  String get shareSaveIn => 'As fotos novas são guardadas em';

  @override
  String get shareSaveHere => 'Guardar aqui';

  @override
  String get shareSaveHint =>
      'O que já está no servidor não é enviado de novo.';

  @override
  String get shareNoAlbum => 'Só guardar, sem álbum';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens estão no servidor',
      one: '1 item está no servidor',
    );
    return '$_temp0';
  }

  @override
  String shareAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens já estavam no álbum',
      one: '1 item já estava no álbum',
    );
    return '$_temp0';
  }

  @override
  String shareNotAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens não foram adicionados',
      one: '1 item não foi adicionado',
    );
    return '$_temp0: já estão no álbum ou o dono não vê a pasta onde estão guardados.';
  }

  @override
  String shareOtherAlbum(String name) {
    return 'Este álbum pertence a $name. Só mostra fotos que $name pode ver, por isso guarde-as numa pasta a que ambos tenham acesso.';
  }

  @override
  String get sharePickFolder => 'Escolher pasta';

  @override
  String get shareOpenAlbum => 'Abrir álbum';

  @override
  String backupPhasePlaces(int done, int total) {
    return 'Restaurando a localização das fotos $done / $total';
  }

  @override
  String backupPlacesDone(int count) {
    return 'Fotos no servidor com a localização restaurada: $count';
  }
}
