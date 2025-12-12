# Swiftcut - Système de raccourcis clavier personnalisé pour macOS

Un remplaçant moderne de skhd entièrement écrit en Swift, avec une interface graphique SwiftUI.

## 🎯 Fonctionnalités

- **Daemon système** : Interception globale des touches via Quartz Event Tap
- **Interface SwiftUI** : Gestion visuelle des raccourcis clavier
- **Rechargement à chaud** : Modification de la configuration sans redémarrer le daemon
- **Support multi-catégories** : Organisation des raccourcis par catégories
- **Blocage d'événements** : Option pour consommer les événements clavier originaux

## 📋 Prérequis

- macOS 11.0 (Big Sur) ou supérieur
- Xcode 13.0 ou supérieur
- Permissions d'accessibilité et de surveillance de l'entrée

## 🏗️ Structure du projet

```
swiftcut/
├── Sources/
│   ├── Shared/              # Code partagé entre daemon et GUI
│   │   ├── Models/
│   │   │   ├── Hotkey.swift
│   │   │   └── Config.swift
│   │   └── ConfigLoader.swift
│   ├── Daemon/              # Target: SwiftcutDaemon (CLI)
│   │   ├── main.swift
│   │   ├── EventTap.swift
│   │   ├── ShortcutManager.swift
│   │   └── ActionExecutor.swift
│   └── GUI/                 # Target: SwiftcutGUI (App)
│       ├── SwiftcutApp.swift
│       ├── Views/
│       │   ├── HotkeyListView.swift
│       │   ├── HotkeyEditorView.swift
│       │   └── SettingsView.swift
│       └── ViewModels/
│           └── HotkeyViewModel.swift
├── Resources/
│   ├── default_config.json
│   └── ch.baitosoft.swiftcut.plist
└── README.md
```

## 🚀 Installation

### 1. Installer le daemon

**Option A : Installation complète (daemon + GUI)**
```bash
./install.sh
```

**Option B : Installation séparée**

Pour le daemon uniquement :
```bash
./build_daemon.sh    # Compiler le daemon
./install_daemon.sh  # Installer le daemon
```

Ce script va :
- Compiler le daemon
- L'installer dans `/usr/local/bin/swiftcut-daemon`
- Configurer le LaunchAgent
- Créer le répertoire de configuration
- Démarrer le daemon

### 2. Construire l'application GUI

```bash
# Construire le bundle d'application
./build_gui.sh
```

Cela créera `SwiftcutGUI.app` dans le répertoire courant.

### 3. Installer l'application GUI (optionnel)

```bash
# Installer dans Applications
./install_gui.sh

# Ou manuellement
cp -r SwiftcutGUI.app /Applications/
```

Vous pouvez aussi simplement ouvrir l'application depuis le répertoire :
```bash
open SwiftcutGUI.app
```

### 4. Configurer les permissions

1. Ouvrez **Réglages Système** → **Confidentialité et sécurité**
2. Activez **Accessibilité** pour `swiftcut-daemon`
3. Activez **Surveillance de l'entrée** pour `swiftcut-daemon`

## 📝 Format de configuration

Le fichier de configuration est stocké dans :
```
~/Library/Application Support/Swiftcut/config.json
```

Format JSON :
```json
{
  "hotkeys": [
    {
      "id": "uuid",
      "keys": "alt-h",
      "command": "yabai -m window --focus west",
      "block": false,
      "category": "Navigation"
    }
  ]
}
```

### Format des touches

Les touches sont représentées comme suit :
- `alt-h` : Option + H
- `cmd-shift-a` : Command + Shift + A
- `ctrl-space` : Control + Espace

Modificateurs supportés :
- `cmd` ou `command` : Command (⌘)
- `ctrl` ou `control` : Control (⌃)
- `alt` ou `option` : Option/Alt (⌥)
- `shift` : Shift (⇧)
- `fn` : Function

## 🔧 Utilisation

### Via l'interface graphique

1. Ouvrez l'application SwiftcutGUI
2. Cliquez sur **+** pour ajouter un raccourci
3. Cliquez sur **Capture** pour enregistrer une combinaison de touches
4. Entrez la commande à exécuter
5. Sauvegardez

### Recharger la configuration

La configuration est automatiquement rechargée lorsque vous sauvegardez depuis l'interface. Vous pouvez aussi envoyer un signal au daemon :

```bash
# Trouver le PID
cat ~/Library/Application\ Support/Swiftcut/daemon.pid

# Envoyer le signal de rechargement
kill -USR1 $(cat ~/Library/Application\ Support/Swiftcut/daemon.pid)
```

## 🛠️ Développement

### Architecture

Le système fonctionne en deux parties :

1. **Daemon** : Processus en arrière-plan qui intercepte les touches globalement
2. **GUI** : Interface utilisateur pour gérer la configuration

Communication :
- La GUI écrit dans `config.json`
- La GUI envoie `SIGUSR1` au daemon pour recharger
- Le daemon lit `config.json` et reconstruit ses mappings

### Compilation

```bash
# Compiler le daemon
swift build -c release --product SwiftcutDaemon

# Compiler la GUI (nécessite Xcode)
xcodebuild -project Swiftcut.xcodeproj -scheme SwiftcutGUI -configuration Release
```

## 📄 Licence

[À définir]

## 🤝 Contribution

Les contributions sont les bienvenues ! N'hésitez pas à ouvrir une issue ou une pull request.

## 🔮 Extensions futures

- Modes / layers (comme Vim)
- Conditions par application active
- Overlay visuel
- Import/export YAML
- Logs visibles dans la GUI
- Système de plugins
- Vue type "raccourcis actifs"

