; Build: ISCC /DAppVersion=0.3 installer\testcompass.iss (done by scripts/build-exe.R)
[Setup]
AppId=TestCompass
AppName=TestCompass
AppVersion={#AppVersion}
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\TestCompass
DisableProgramGroupPage=yes
DisableDirPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=TestCompass-Setup-{#AppVersion}
SetupIconFile=testcompass.ico
UninstallDisplayIcon={app}\testcompass.ico
ShowLanguageDialog=yes
LanguageDetectionMethod=none

[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\TestCompass\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\TestCompass"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\TestCompass.vbs"""; IconFilename: "{app}\testcompass.ico"
Name: "{autodesktop}\TestCompass"; Filename: "{sys}\wscript.exe"; Parameters: """{app}\TestCompass.vbs"""; IconFilename: "{app}\testcompass.ico"; Tasks: desktopicon

[Run]
Filename: "{sys}\wscript.exe"; Parameters: """{app}\TestCompass.vbs"""; Description: "{cm:LaunchProgram,TestCompass}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; only what we create; foreign files in {app} must survive (Inno removes {app} itself if empty)
Type: files; Name: "{app}\lang.txt"
Type: filesandordirs; Name: "{app}\R"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  Lang: String;
begin
  if CurStep = ssPostInstall then
  begin
    if ActiveLanguage = 'english' then Lang := 'en' else Lang := 'tr';
    SaveStringToFile(ExpandConstant('{app}\lang.txt'), Lang, False);
  end;
end;
