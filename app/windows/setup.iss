; Installationsprogramm für Windows (Inno Setup 6). Aufruf nach „flutter build windows --release“:
;   iscc /DVersion=0.1.0 app\windows\setup.iss
; Installiert nur für den angemeldeten Benutzer und braucht darum keine Administratorrechte.
; Gespeicherte Entwürfe liegen in %APPDATA% und bleiben beim Deinstallieren erhalten.
#ifndef Version
  #error Version fehlt, Aufruf mit /DVersion=0.1.0
#endif

[Setup]
; Die Kennung nie ändern, sonst erkennt Windows eine neue Fassung nicht als Aktualisierung
AppId={{6E3F53DF-5A7E-4651-AD20-AB6E0C784302}
AppName=Open Horn Designer
AppVersion={#Version}
AppVerName=Open Horn Designer {#Version}
AppPublisher=Open Speaker Tools
AppPublisherURL=https://github.com/mlh-audio/open-horn-designer
AppSupportURL=https://github.com/mlh-audio/open-horn-designer/issues
VersionInfoVersion={#Version}
DefaultDirName={autopf}\Open Horn Designer
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
DisableProgramGroupPage=yes
DisableDirPage=auto
SetupIconFile=runner\resources\app_icon.ico
UninstallDisplayIcon={app}\open_horn_designer.exe
WizardStyle=modern
SolidCompression=yes
OutputDir=..\..\pakete
OutputBaseFilename=open-horn-designer-setup

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
Source: "..\..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\..\docs\THIRD-PARTY.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Open Horn Designer"; Filename: "{app}\open_horn_designer.exe"
Name: "{autodesktop}\Open Horn Designer"; Filename: "{app}\open_horn_designer.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\open_horn_designer.exe"; Description: "{cm:LaunchProgram,Open Horn Designer}"; Flags: nowait postinstall skipifsilent
