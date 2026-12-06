program TestReleaseGUI;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Controls, Classes, SysUtils, StdCtrls,
 ExtCtrls, Buttons, LCLIntf, MainForm, WorkspaceBrowser, DarkControls, AppPaths,AboutDialog;
type
 TRunner=class
 Window:TCalcForm; Timer:TTimer; Started:QWord;
 Help,CloseButton:TDarkCommand; Browser:TWorkspaceBrowser; Ready:Boolean;
 Count,Commands,RowTop:Integer; RowParent:TWinControl; CapturedPDF:string;
 function OpenPDF(Path:string):Boolean;
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False;
procedure Check(Value:Boolean; const MessageText:string);
begin if not Value then raise Exception.Create(MessageText) end;
function TRunner.OpenPDF(Path:string):Boolean;
begin CapturedPDF:=Path; Result:=FileExists(Path) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if C is TDarkCommand then begin
 Inc(Commands); Check(C.Hint<>'','Command hint missing');
 if C.Caption='Help' then Help:=TDarkCommand(C);
 if C.Caption='Close' then CloseButton:=TDarkCommand(C);
 end;
 if (C is TLabel) and (Pos('Preview updated',C.Caption)>0) then Ready:=True;
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Tick(Sender:TObject);
var About:TAboutDialog; ProjectLink,RepoLink,LinkedInLink:Boolean; I,J:Integer; Bar:TWinControl; B:TSpeedButton; S:TStringList; UserFile,Workspace:string;
begin
 try
 Check(GetTickCount64-Started<30000,'Preview did not become ready');
 Ready:=False; Commands:=0; Visit(Window); if not Ready then Exit;
 Timer.Enabled:=False;
 Check(Commands=14,'Expected fourteen main commands'); Check(Assigned(Help) and Assigned(CloseButton),'Help/Close missing');
 Check((Help.Parent=CloseButton.Parent) and (Help.Left<CloseButton.Left) and (Help.Top=CloseButton.Top),'Help must precede Close');
 Check(CloseButton.Left+CloseButton.Width<=CloseButton.Parent.ClientWidth,'Toolbar command clipped');
 Check(Assigned(Browser),'Workspace browser missing'); Count:=0; RowParent:=nil;
 for I:=0 to Browser.ControlCount-1 do if Browser.Controls[I] is TWinControl then begin
 Bar:=TWinControl(Browser.Controls[I]);
 for J:=0 to Bar.ControlCount-1 do if Bar.Controls[J] is TSpeedButton then begin
 B:=TSpeedButton(Bar.Controls[J]);
 if Count=0 then begin RowParent:=Bar; RowTop:=B.Top end;
 Check((B.Parent=RowParent) and (B.Top=RowTop),'File buttons are not in one row');
 Check((B.Caption='') and (B.Hint<>'') and not B.Glyph.Empty,'File action icon or hint missing');
 Check(B.Left+B.Width<=Bar.ClientWidth,'File action clipped'); Inc(Count);
 end; end;
 Check(Count=8,'Expected eight tree controls');
 About:=TAboutDialog.Create(Window);
 try
 ProjectLink:=False; RepoLink:=False; LinkedInLink:=False;
 for I:=0 to About.ComponentCount-1 do if About.Components[I] is TLabel then begin
 ProjectLink:=ProjectLink or (TLabel(About.Components[I]).Hint='https://trametools/tm');
 RepoLink:=RepoLink or (TLabel(About.Components[I]).Hint='https://github.com/TrameGit/tramemath-app');
 LinkedInLink:=LinkedInLink or (TLabel(About.Components[I]).Hint='https://www.linkedin.com/in/paulo-ormonde-75354836/');
 end;
 Check(ProjectLink and RepoLink and LinkedInLink,'About project/source/author links missing');
 finally About.Free end;
 OpenDocumentWidgetsetImplementation:=@OpenPDF;
 Help.Click; Check((CapturedPDF=TutorialFileName) and FileExists(CapturedPDF),'Help PDF lookup failed');
 if GetEnvironmentVariable('TRAMEMATH_TEST_INSTALLED')='1' then begin
 Workspace:=DefaultWorkspace; Check(Pos(GetEnvironmentVariable('XDG_DATA_HOME'),Workspace)=1,'Workspace is not in writable user data');
 Check(FileExists(Workspace+'/00-start-here.calc'),'Example seeding failed');
 Check(FileExists(Workspace+'/tutorial/12-beam-study.calc'),'Tutorial seeding failed');
 Check(FileExists(Workspace+'/tutorial/15-smath-source.sm'),'SMath tutorial source seeding failed');
 UserFile:=Workspace+'/00-start-here.calc'; S:=TStringList.Create;
 try S.Text:='User-edited worksheet'; S.SaveToFile(UserFile); DefaultWorkspace; S.LoadFromFile(UserFile); Check(Pos('User-edited worksheet',S.Text)=1,'Existing user file overwritten') finally S.Free end;
 end;
 WriteLn('Release GUI passed: eight tree icons in one row, hints, fourteen commands and About links, Help before Close, PDF lookup and writable workspace.');
 Application.Terminate;
 except on E:Exception do begin Timer.Enabled:=False; Failed:=True; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 Application.Initialize; R:=TRunner.Create;
 Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=200; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
