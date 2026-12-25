enum GameOpenResult {
  done,
  wrongAccount,
  bigUpdate,
  timeout,
  cannotStart,
  failed,
}

abstract interface class GameOpener {
  Future<GameOpenResult> openFor(int userId);
}
