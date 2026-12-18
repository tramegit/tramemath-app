unit ApplicationState;
{$mode objfpc}{$H+}
interface
uses SysUtils,SystemSettings;
type
 TFolderPaths=array of string;
 TApplicationState=record
  Prefs:TSystemPrefs;
  RecentFolders,FavoriteFolders:TFolderPaths;
  DarkPage,Autocomplete,SidePanel:Boolean;
  Workspace,CurrentFile:string;
  Left,Top,Width,Height,SidebarWidth,EditorWidth,FileTreeHeight:Integer;
  Maximized,AutoRender,Substitution,LineNumbers,DarkEditor,HideSettings,SinglePage:Boolean;
  EditorSize,ZoomMode,Quality,Page,CaretX,CaretY,TopLine:Integer;
  PreviewZoom:Double;
 end;
function DefaultApplicationState:TApplicationState;
function StateFileName:string;
function LoadApplicationState:TApplicationState;
procedure SaveApplicationState(const State:TApplicationState);
implementation
uses Classes,IniFiles,Math;
function StateFileName:string;
var Root:string;
begin
 Result:=GetEnvironmentVariable('TRAMEMATH_STATE_FILE'); if Result<>'' then Exit;
 Root:=GetEnvironmentVariable('XDG_CONFIG_HOME'); if (Root='') or (Root[1]<>'/') then Root:=GetUserDir+'.config';
 Result:=IncludeTrailingPathDelimiter(Root)+'tramemath-qt5/state.ini';
end;
function DefaultApplicationState:TApplicationState;
begin
 Result:=Default(TApplicationState); Result.Prefs.Keys:=DefaultKeys; Result.Prefs.Language:=-1; Result.SidePanel:=True; Result.Width:=1440; Result.Height:=900; Result.Left:=-1; Result.Top:=-1;
 Result.SidebarWidth:=250; Result.EditorWidth:=500; Result.FileTreeHeight:=320;
 Result.AutoRender:=True; Result.Substitution:=True; Result.LineNumbers:=True; Result.EditorSize:=11;
 Result.Quality:=1; Result.ZoomMode:=1; Result.PreviewZoom:=100; Result.Page:=1; Result.CaretX:=1; Result.CaretY:=1; Result.TopLine:=1;
end;
function LoadApplicationState:TApplicationState;
var Cmd:TCommandId; F:TIniFile; NativeDir,OldDir:string;
 procedure LoadPaths(const Section:string; out Paths:TFolderPaths);
 var I:Integer; Keys:TStringList;
 begin
  Keys:=TStringList.Create;
  try
   F.ReadSection(Section,Keys); SetLength(Paths,Keys.Count);
   for I:=0 to High(Paths) do Paths[I]:=F.ReadString(Section,IntToStr(I),'');
  finally Keys.Free end;
 end;
begin
 Result:=DefaultApplicationState;
 try
 F:=TIniFile.Create(StateFileName);
 try
 LoadPaths('RecentFolders',Result.RecentFolders); LoadPaths('FavoriteFolders',Result.FavoriteFolders);
 Result.Prefs.Language:=EnsureRange(F.ReadInteger('System','Language',-1),-1,High(LanguageCodes));
 for Cmd:=Low(Cmd) to High(Cmd) do
  Result.Prefs.Keys[Cmd]:=EnsureRange(F.ReadInteger('Shortcuts',CommandNames[Cmd],DefaultKeys[Cmd]),0,65535);
 Result.DarkPage:=F.ReadBool('Preview','DarkPage',False);
 Result.Autocomplete:=F.ReadBool('Editor','Autocomplete',False);
 Result.SidePanel:=F.ReadBool('Window','SidePanel',True);
 Result.Workspace:=F.ReadString('Files','Workspace',''); Result.CurrentFile:=F.ReadString('Files','Current','');
 // Restore example paths saved by the former teste/native build.
 NativeDir:=IncludeTrailingPathDelimiter(ExpandFileName(ExtractFilePath(ParamStr(0))+'../'));
 OldDir:=ExpandFileName(NativeDir+'../teste/native')+PathDelim;
 if not DirectoryExists(OldDir) then begin
  if Pos(OldDir,Result.Workspace)=1 then Result.Workspace:=NativeDir+Copy(Result.Workspace,Length(OldDir)+1,MaxInt);
  if Pos(OldDir,Result.CurrentFile)=1 then Result.CurrentFile:=NativeDir+Copy(Result.CurrentFile,Length(OldDir)+1,MaxInt);
 end;
 Result.Left:=F.ReadInteger('Window','Left',-1); Result.Top:=F.ReadInteger('Window','Top',-1);
 Result.Width:=EnsureRange(F.ReadInteger('Window','Width',1440),800,16000); Result.Height:=EnsureRange(F.ReadInteger('Window','Height',900),500,10000);
 Result.SidebarWidth:=EnsureRange(F.ReadInteger('Window','Sidebar',250),250,1500); Result.EditorWidth:=EnsureRange(F.ReadInteger('Window','Editor',500),320,5000);
 Result.FileTreeHeight:=EnsureRange(F.ReadInteger('Window','FilesHeight',320),120,3000); Result.Maximized:=F.ReadBool('Window','Maximized',False);
 Result.AutoRender:=F.ReadBool('Editor','Automatic',True); Result.Substitution:=F.ReadBool('Editor','Substitution',True);
 Result.LineNumbers:=F.ReadBool('Editor','LineNumbers',True); Result.DarkEditor:=F.ReadBool('Editor','Dark',False); Result.HideSettings:=F.ReadBool('Editor','HideSettings',False);
 Result.EditorSize:=EnsureRange(F.ReadInteger('Editor','FontSize',11),6,40);
 Result.CaretX:=Max(1,F.ReadInteger('Editor','CaretX',1)); Result.CaretY:=Max(1,F.ReadInteger('Editor','CaretY',1)); Result.TopLine:=Max(1,F.ReadInteger('Editor','TopLine',1));
 Result.SinglePage:=F.ReadBool('Preview','SinglePage',False); Result.Page:=EnsureRange(F.ReadInteger('Preview','Page',1),1,10000);
 Result.ZoomMode:=EnsureRange(F.ReadInteger('Preview','ZoomMode',1),0,2); Result.PreviewZoom:=F.ReadFloat('Preview','Zoom',100);
 if IsNan(Result.PreviewZoom) or IsInfinite(Result.PreviewZoom) then Result.PreviewZoom:=100; Result.PreviewZoom:=EnsureRange(Result.PreviewZoom,10,500);
 Result.Quality:=EnsureRange(F.ReadInteger('Preview','Quality',1),0,2);
 finally F.Free end;
 except Result:=DefaultApplicationState end;
end;
procedure SaveApplicationState(const State:TApplicationState);
var Cmd:TCommandId; F:TMemIniFile; Path,Temp:string; I:Integer;
begin
 Path:=StateFileName; ForceDirectories(ExtractFilePath(Path)); Temp:=Path+'.tmp-'+IntToStr(GetProcessID); F:=TMemIniFile.Create(Temp);
 try
 for I:=0 to High(State.RecentFolders) do F.WriteString('RecentFolders',IntToStr(I),State.RecentFolders[I]);
 for I:=0 to High(State.FavoriteFolders) do F.WriteString('FavoriteFolders',IntToStr(I),State.FavoriteFolders[I]);
 F.WriteInteger('System','Language',State.Prefs.Language);
 for Cmd:=Low(Cmd) to High(Cmd) do F.WriteInteger('Shortcuts',CommandNames[Cmd],State.Prefs.Keys[Cmd]);
 F.WriteBool('Preview','DarkPage',State.DarkPage);
 F.WriteBool('Editor','Autocomplete',State.Autocomplete);
 F.WriteBool('Window','SidePanel',State.SidePanel);
 F.WriteString('Files','Workspace',State.Workspace); F.WriteString('Files','Current',State.CurrentFile);
 F.WriteInteger('Window','Left',State.Left); F.WriteInteger('Window','Top',State.Top); F.WriteInteger('Window','Width',State.Width); F.WriteInteger('Window','Height',State.Height);
 F.WriteInteger('Window','Sidebar',State.SidebarWidth); F.WriteInteger('Window','Editor',State.EditorWidth); F.WriteInteger('Window','FilesHeight',State.FileTreeHeight); F.WriteBool('Window','Maximized',State.Maximized);
 F.WriteBool('Editor','Automatic',State.AutoRender); F.WriteBool('Editor','Substitution',State.Substitution); F.WriteBool('Editor','LineNumbers',State.LineNumbers); F.WriteBool('Editor','Dark',State.DarkEditor); F.WriteBool('Editor','HideSettings',State.HideSettings); F.WriteInteger('Editor','FontSize',State.EditorSize);
 F.WriteInteger('Editor','CaretX',State.CaretX); F.WriteInteger('Editor','CaretY',State.CaretY); F.WriteInteger('Editor','TopLine',State.TopLine);
 F.WriteBool('Preview','SinglePage',State.SinglePage); F.WriteInteger('Preview','Page',State.Page); F.WriteInteger('Preview','ZoomMode',State.ZoomMode); F.WriteFloat('Preview','Zoom',State.PreviewZoom); F.WriteInteger('Preview','Quality',State.Quality);
 F.UpdateFile;
 if not RenameFile(Temp,Path) then raise Exception.Create('Could not save application state.');
 finally F.Free; DeleteFile(Temp) end;
end;
end.
