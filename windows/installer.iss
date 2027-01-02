; Makes build\StremBloom-Setup.exe. windows\build.ps1 calls this, after building the app.
; For one user, without administrator, next to the normal Stremio. Stremio's server.js is not in our download:
; the installer gets it from Stremio itself, and only uses it when it is exactly the file we tested.
#define public Dependency_NoExampleSetup
#include "..\build\windows\setup\CodeDependencies.iss"

[Setup]
AppId={{B1D5C3B7-3A0E-4F6C-9C67-5E2F8A7D41C9}
AppName=StremBloom
AppVersion={#AppVersion}
AppVerName=StremBloom {#AppVersion}
AppPublisher=StremBloom
AppPublisherURL=https://github.com/RobinMiljoen/StremBloom-Stremio
AppSupportURL=https://github.com/RobinMiljoen/StremBloom-Stremio/issues
DefaultDirName={autopf}\StremBloom
SetupMutex=StremBloomSetup
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
SourceDir=..
OutputDir=build
OutputBaseFilename=StremBloom-Setup
SetupIconFile=windows\strembloom.ico
UninstallDisplayIcon={app}\StremBloom.exe
LicenseFile=LICENSE
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: desktopicon; Description: "Put StremBloom on the desktop"

[Files]
Source: "build\windows\target\x86_64-pc-windows-msvc\release\stremio-shell-ng.exe"; DestDir: "{app}"; DestName: "StremBloom.exe"; Flags: ignoreversion
Source: "build\windows\anime-glow.glsl"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\windows\libmpv-2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\windows\bin\*"; DestDir: "{app}"; Flags: ignoreversion
Source: "LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "NOTICE.md"; DestDir: "{app}"; DestName: "NOTICE.txt"; Flags: ignoreversion
Source: "https://raw.githubusercontent.com/Stremio/stremio-shell-ng/{#StremioCommit}/server.js"; DestDir: "{app}"; DestName: "server.js"; ExternalSize: 6900000; Hash: "{#ServerHash}"; Flags: external download ignoreversion; Check: NeedsServer

[Icons]
Name: "{autoprograms}\StremBloom"; Filename: "{app}\StremBloom.exe"
Name: "{autodesktop}\StremBloom"; Filename: "{app}\StremBloom.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\StremBloom.exe"; Description: "Start StremBloom"; Flags: nowait postinstall skipifsilent
Filename: "{app}\StremBloom.exe"; Flags: nowait; Check: IsUpdate

[UninstallDelete]
Type: files; Name: "{app}\server.js"
Type: filesandordirs; Name: "{localappdata}\StremBloom\updates"
Type: dirifempty; Name: "{localappdata}\StremBloom"

[Code]
const
  LinkKey = 'Software\Classes\stremio';

{ The Update button starts this with /SILENT /UPDATE=1 }
function IsUpdate: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:UPDATE|0}') = '1');
end;

function InitializeSetup: Boolean;
begin
  Dependency_AddWebView2;
  Result := True;
end;

function NeedsServer: Boolean;
var
  Server: String;
begin
  Server := ExpandConstant('{app}\server.js');
  Result := True;
  if FileExists(Server) then
    Result := CompareText(GetSHA256OfFile(Server), '{#ServerHash}') <> 0;
end;

function LinksAreOurs: Boolean;
var
  Command: String;
begin
  Result := RegQueryStringValue(HKCU, LinkKey + '\shell\open\command', '', Command) and
    (CompareText(Command, ExpandConstant('"{app}\StremBloom.exe" "%1"')) = 0);
end;

{ stremio:// links install add-ons. Only for us if no other app has them, such as the normal Stremio }
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and (LinksAreOurs or not RegKeyExists(HKCR, 'stremio')) then
  begin
    RegWriteStringValue(HKCU, LinkKey, '', 'URL:Stremio');
    RegWriteStringValue(HKCU, LinkKey, 'URL Protocol', '');
    RegWriteStringValue(HKCU, LinkKey + '\shell\open\command', '', ExpandConstant('"{app}\StremBloom.exe" "%1"'));
  end;
end;

{ An update that is still busy holds on to our files, so let it finish first. 30 seconds at most }
function InitializeUninstall: Boolean;
var
  Tries: Integer;
begin
  Tries := 0;
  while CheckForMutexes('StremBloomSetup') and (Tries < 60) do
  begin
    Sleep(500);
    Tries := Tries + 1;
  end;
  Result := True;
end;

{ A file that Windows is still removing counts as gone for FileExists. This one still sees it }
function IsInFolder(Name: String): Boolean;
var
  Found: TFindRec;
begin
  Result := FindFirst(Name, Found);
  if Result then
    FindClose(Found);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Server: String;
  Tries: Integer;
begin
  if (CurUninstallStep = usUninstall) and LinksAreOurs then
    RegDeleteKeyIncludingSubkeys(HKCU, LinkKey);
  if CurUninstallStep = usPostUninstall then
  begin
    { Seen in a test: this one can still be held for a moment by a StremBloom that was just closed }
    Server := ExpandConstant('{app}\server.js');
    Tries := 0;
    while IsInFolder(Server) and (Tries < 80) do
    begin
      DeleteFile(Server);
      Sleep(250);
      Tries := Tries + 1;
    end;
    { These were not empty yet when the uninstaller tried them. With your login in it, the first one stays }
    RemoveDir(ExpandConstant('{app}'));
    DelTree(ExpandConstant('{localappdata}\StremBloom\updates'), True, True, True);
    RemoveDir(ExpandConstant('{localappdata}\StremBloom'));
  end;
  if (CurUninstallStep = usPostUninstall) and not UninstallSilent then
    if MsgBox('Also remove your login and options? The normal Stremio keeps its own.', mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
    begin
      DelTree(ExpandConstant('{app}\StremBloom.exe.WebView2'), True, True, True);
      DelTree(ExpandConstant('{userappdata}\StremBloom'), True, True, True);
      RemoveDir(ExpandConstant('{app}'));
    end;
end;
