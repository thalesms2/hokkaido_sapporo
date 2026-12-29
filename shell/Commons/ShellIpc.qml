import QtQuick
import Quickshell.Io

// IpcHandler que também responde pelo socket do shell (ver IpcRegistry).
// Continua acessível por `qs -c hokkaido_sapporo ipc call <alvo> <método>`.
// Só a primeira cópia viva de um alvo fica ativa; a próxima assume quando ela some.
IpcHandler {
  id: handler
  enabled: IpcRegistry.leads(handler, IpcRegistry.revision)
  onTargetChanged: IpcRegistry.touch()
  Component.onCompleted: IpcRegistry.register(handler)
  Component.onDestruction: IpcRegistry.unregister(handler)
}
