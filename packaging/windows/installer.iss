; Inno Setup 6 Script for RoboOlymp Theory (Windows 10/11 x86_64)
#define MyAppName "RoboOlymp Theory"
#define MyAppVersion "1.0.0"
#define MyAppExeName "robo_olymp_theory.exe"

[Setup]
AppId={{8D6B4A31-5E29-4B1E-9C12-A3B7F1E84011}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher=RoboOlymp Theory
DefaultDirName={autopf}\RoboOlympTheory
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
OutputDir=..\..\dist
OutputBaseFilename=RoboOlympTheory-Setup-win-x64
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
