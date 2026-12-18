program TestPreviewSettings;
{$mode objfpc}{$H+}
uses Classes,SysUtils,ApplicationState,DocumentOptions,DocAppearance,OptionStyles,CalcMetadata,MD5;
procedure Check(Value:Boolean; const Message:string);
begin if not Value then raise Exception.Create(Message) end;
var State,ReadState:TApplicationState; O,R:TDocumentOptions; M,Loaded:TDocumentMetadata; L:TStringList;
 Root,Style,ImagePath,Source,Body,Header:string; Failed:Boolean;
begin
 Root:=IncludeTrailingPathDelimiter(ExtractFilePath(StateFileName)); ForceDirectories(Root+'original'); ForceDirectories(Root+'target');
 State:=DefaultApplicationState; Check(State.Quality=1,'Standard must be the default'); State.CurrentFile:='/tmp/project/sample.calc'; State.Workspace:='/tmp/project';
 State.PreviewZoom:=175; State.Quality:=2; State.Page:=8; State.SinglePage:=True; State.DarkEditor:=True; State.HideSettings:=True; State.AutoRender:=False; State.Width:=1366; State.CaretY:=25;
 SaveApplicationState(State); ReadState:=LoadApplicationState;
 Check((ReadState.CurrentFile=State.CurrentFile) and (ReadState.PreviewZoom=175) and (ReadState.Quality=2) and (ReadState.Page=8) and ReadState.SinglePage and ReadState.DarkEditor and ReadState.HideSettings and not ReadState.AutoRender and (ReadState.CaretY=25),'Application state round trip');
 O:=DefaultDocumentOptions; O.HeaderImageHeight:=24; Source:=WriteDocumentOptions('Body',O); R:=ReadDocumentOptions(Source); Check(R.HeaderImageHeight=24,'Header height round trip');
 Check(ReadDocumentOptions('Body').HeaderImageHeight=12,'Legacy default header height');
 L:=TStringList.Create;
 try
 L.Text:='test-image-original'; ImagePath:=Root+'original/logo.png'; L.SaveToFile(ImagePath);
 O.HeaderImage:='logo.png'; M:=Default(TDocumentMetadata); M.Language:='pt'; M.Title:='Original document'; M.CoverImage:='logo.png'; M.ClientImage:='logo.png';
 if FileExists(IncludeTrailingPathDelimiter(StylesDirectory)+'With images.calcstyle') then DeleteStyle(IncludeTrailingPathDelimiter(StylesDirectory)+'With images.calcstyle');
 Style:=SaveDocumentStyle('With images',O,M,Root+'original'); L.LoadFromFile(Style); R:=ReadDocumentOptions(L.Text); ReadMetadata(L.Text,Loaded,Body,Header);
 Check(FileExists(IncludeTrailingPathDelimiter(StylesDirectory)+R.HeaderImage),'Header image not copied');
 Check((Loaded.CoverImage<>'') and (Loaded.ClientImage<>''),'Company/client images lost');
 DeleteFile(ImagePath);
 Loaded:=Default(TDocumentMetadata); Loaded.Title:='New document'; Loaded.Language:='es';
 LoadDocumentStyle(Style,Root+'target',R,Loaded);
 Check((Loaded.Title='New document') and (Loaded.Language='es'),'Style replaced document identity');
 Check(FileExists(Root+'target/'+R.HeaderImage) and FileExists(Root+'target/'+Loaded.CoverImage) and FileExists(Root+'target/'+Loaded.ClientImage),'Style images cannot be used after originals are deleted');
 Check(R.HeaderImageHeight=24,'Style lost header height');
 Check(Pos('height: 24mm',AppearancePreamble(R,Root+'target/document.calc',False))>0,'Header height not applied to Typst');
 L.Text:='different logo'; L.SaveToFile(ImagePath); O.HeaderImage:='logo.png';
 SaveDocumentStyle('With images',O,M,Root+'original',Style); L.LoadFromFile(Style); O:=ReadDocumentOptions(L.Text);
 Check(ExtractFileName(O.HeaderImage)<>ExtractFileName(R.HeaderImage),'Different image contents reused the old filename');
 O.HeaderImage:='../outside.png'; Failed:=False; try SaveDocumentStyle('Invalid',O,M,Root+'original') except Failed:=True end; Check(Failed,'Style image traversal accepted');
 WriteLn('Application state, quality defaults, header height, portable style assets, identity preservation, content collisions and traversal checks passed.');
 finally L.Free end;
end.
