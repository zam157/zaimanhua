#define AppName "再漫画X"
#define ExeName "ZAI-X.exe"

[Setup]
AppId={{14561271-8DA7-4DB6-9749-5C473F134B3F}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=zam157
AppPublisherURL=https://github.com/zam157/zaimanhua
AppUpdatesURL=https://github.com/zam157/zaimanhua/releases/latest
VersionInfoVersion={#NumericVersion}
VersionInfoProductTextVersion={#AppVersion}
VersionInfoDescription={#AppName} 安装程序
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\ZAI-X
DisableProgramGroupPage=yes
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#ExeName}
; lib/app/single_instance.dart + windows_single_instance's native suffix.
AppMutex=com.xycz.zmhx.win.mutex
RestartApplications=no
WizardStyle=modern dynamic
Compression=lzma2
SolidCompression=yes
OutputBaseFilename=ZAI-X-windows-x64-Setup

[Languages]
Name: "zhcn"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#Payload}\{#ExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\{#AppName}"; Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"
Name: "{userdesktop}\{#AppName}"; Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
