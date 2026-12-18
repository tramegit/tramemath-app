program TestWorkspaceQt;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,ExtCtrls,StdCtrls,LCLType,
 SynEdit,SynEditKeyCmds,WorkspaceBrowser,MainForm,ApplicationState,Menus,Spin,OptionsDialog,Graphics,ComCtrls,SystemSettings,InterfaceText,CalcHighlighter;
var OptionsBar:TControl; Suggestions:TListBox; Auto,NumberBox:TCheckBox; Dialog:TOptionsDialog; Start:TSpinEdit; Capture:TBitmap; F:TCalcForm; Side,Numbers:TCheckBox; Pane,Source,Bar:TControl; Browser:TWorkspaceBrowser;
 Editor:TSynEdit; Status:TLabel; I,W:Integer; K:Word; Path:string; State:TApplicationState; Menu:TPopupMenu;
procedure Check(Value:Boolean; const Msg:string);
begin if not Value then begin Writeln(StdErr,Msg); Halt(1) end end;
procedure Pump;
var J:Integer;
begin for J:=1 to 15 do begin Application.ProcessMessages; Sleep(10) end end;
procedure Complete(const Prefix,Expected:string);
var C:Char; Key:Word;
begin
 Editor.Text:='>>'+LineEnding+'MyVariable = 4'+LineEnding+'x = ';
 Editor.LogicalCaretXY:=Point(5,3); Editor.SetFocus;
 for C in Prefix do begin Editor.CommandProcessor(ecChar,C,nil); Application.ProcessMessages end;
 Check(Suggestions.Visible and (Suggestions.Items.IndexOf(Expected)>=0),'Missing suggestion '+Expected+' for '+Editor.Lines[2]+' items '+Suggestions.Items.Text);
 while Suggestions.Items[Suggestions.ItemIndex]<>Expected do begin Key:=VK_DOWN; F.OnKeyDown(F,Key,[]) end;
 Key:=VK_TAB; F.OnKeyDown(F,Key,[]);
 Check((Key=0) and not Suggestions.Visible and (Editor.Lines[2]='x = '+Expected),'Tab result: '+Editor.Lines[2]);
end;
type
 TSettingsTest=class
  Language:Integer;
  procedure Configure(Data:PtrInt);
 end;
var Tester:TSettingsTest;
procedure TSettingsTest.Configure(Data:PtrInt);
var D:TOptionsDialog; Field:TEdit; Key:Word; J:Integer; Pages:TPageControl;
begin
 D:=Screen.ActiveCustomForm as TOptionsDialog;
 Pages:=TPageControl(D.FindComponent('OptionsPages'));
 Pages.ActivePageIndex:=Pages.PageCount-1;
 Check(Pages.ActivePage.Caption=UIString('System'),'System page');
 TComboBox(D.FindComponent('SystemLanguage')).ItemIndex:=Language;
 Field:=TEdit(D.FindComponent('Shortcut0'));
 Key:=VK_S; Field.OnKeyDown(Field,Key,[ssCtrl]);
 Check(D.Prefs.Keys[cmdSide]<>Menus.ShortCut(VK_S,[ssCtrl]),'Duplicate shortcut');
 Key:=VK_F7; Field.OnKeyDown(Field,Key,[]);
 Check(D.Prefs.Keys[cmdSide]=VK_F7,'Shortcut capture');
 for J:=0 to D.ComponentCount-1 do if (D.Components[J] is TButton) and TButton(D.Components[J]).Default then begin
  TButton(D.Components[J]).Click; Exit
 end;
 Check(False,'Apply missing')
end;
procedure TestSystem;
var Before:string; I:Integer; Highlighter:TCalcHighlighter;
begin
 Before:=Editor.Text;
 Highlighter:=TCalcHighlighter.Create(nil);
 try
  Highlighter.SetLine('>> code',0);
  while not Highlighter.GetEol and (Highlighter.GetToken<>'code') do Highlighter.Next;
  Check((Highlighter.GetToken='code') and (Highlighter.GetTokenKind=Ord(ctKeyword)),'Highlight code')
 finally Highlighter.Free end;
 Check(DefaultKeys[cmdOptions]=Menus.ShortCut(VK_OEM_COMMA,[ssCtrl]),'Ctrl comma');
 Check(DefaultKeys[cmdDarkPage]=Menus.ShortCut(VK_D,[ssCtrl,ssShift]),'Ctrl Shift D');
 Tester:=TSettingsTest.Create;
 try
  for I:=1 to Length(LanguageCodes) do begin
   Tester.Language:=I mod Length(LanguageCodes);
   Application.QueueAsyncCall(@Tester.Configure,0);
   K:=VK_OEM_COMMA; F.OnKeyDown(F,K,[ssCtrl]); Pump;
   State:=LoadApplicationState;
   Check((State.Prefs.Language=Tester.Language) and (State.Prefs.Keys[cmdSide]=VK_F7),'Persist system');
   Check(Side.Caption=UIString('Side panel'),'Language switch');
   Check(Editor.Text=Before,'System changed source');
   K:=VK_F7; F.OnKeyDown(F,K,[]); Check(not Side.Checked,'New shortcut');
   K:=VK_F7; F.OnKeyDown(F,K,[]); Check(Side.Checked,'Restore sidebar')
  end
 finally Tester.Free end
end;
begin
 Application.Initialize; Application.CreateForm(TCalcForm,F); F.SetBounds(0,0,1400,850); F.Show; Pump;
 Side:=TCheckBox(F.FindComponent('SidePanel')); Numbers:=TCheckBox(F.FindComponent('LineNumbers'));
 Source:=TControl(F.FindComponent('SourcePane')); Bar:=TControl(F.FindComponent('MainToolbar'));
 Pane:=TControl(F.FindComponent('WorkspacePane')); Status:=TLabel(F.FindComponent('StatusMessage'));
 for I:=0 to F.ComponentCount-1 do begin
  if F.Components[I] is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(F.Components[I]);
  if F.Components[I] is TSynEdit then Editor:=TSynEdit(F.Components[I]);
 end;
 Check((Side.Parent=Numbers.Parent) and (Side.Left<Numbers.Left),'Editor toolbar order');
 Side.Checked:=False; Pump; Check(not Pane.Visible and (Source.Left=0),'Hide sidebar');
 Side.Checked:=True; Pump; Check(Pane.Visible and (Source.Left>=Pane.Width),'Restore sidebar');
 OptionsBar:=TControl(F.FindComponent('MainOptions'));
 Check((Bar.Top+Bar.Height<=OptionsBar.Top) and (OptionsBar.Height>0),'Toolbar order');
 W:=Source.Width; TDarkCommand(F.FindComponent('FullScreenButton')).Click; Pump;
 Check(not Bar.Visible and not Pane.Visible and (Abs(2*Source.Width-Source.Parent.ClientWidth)<=1),'Half width');
 K:=VK_F11; F.OnKeyDown(F,K,[]); Pump;
 Check(Bar.Visible and Pane.Visible and (Source.Width=W) and (Source.Left>=Pane.Width),'Restore after F11');
 for I:=1 to 40 do begin Pump; if Status.ShowHint then Break end;
 Check(Status.ShowHint,'Missing error link: '+Status.Caption);
 Capture:=F.GetFormImage;
 try
  Check(ColorToRGB(Capture.Canvas.Pixels[Editor.ClientToScreen(Point(Editor.ClientWidth-40,0)).X-F.ClientOrigin.X,
   Editor.ClientToScreen(Point(0,6*Editor.LineHeight-Editor.LineHeight div 2)).Y-F.ClientOrigin.Y])=$CECEFF,'Missing background on line 6');
 finally Capture.Free end;
 Status.OnClick(Status); Check(Editor.LogicalCaretXY.Y=6,'Wrong error line: '+Status.Caption);
 for I:=1 to 6 do begin
  Path:=IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(1))+'folder'+IntToStr(I));
  ForceDirectories(Path); Browser.OnDirectoryRequest(Browser,Path);
 end;
 Browser.FavoriteButton.Click;
 Menu:=TPopupMenu(F.FindComponent('FoldersMenu')); Menu.OnPopup(Menu);
 Check((Menu.Items.Count=3) and (Menu.Items[1].Count=7) and (Menu.Items[2].Count=1),'Folder menu');
 Menu.Items[1].Items[1].Click;
 Check(Browser.Directory=Menu.Items[1].Items[1].Hint,'Recent path');
 Menu.Items[2].Items[0].Click;
 Check(Browser.Directory=Path,'Favorite path');
 Editor.SelectAll; Editor.SelText:='# Valid'; Pump; Check(not Status.ShowHint,'Stale error');
 State:=LoadApplicationState;
 Check((Length(State.RecentFolders)=7) and (State.RecentFolders[0]=Path),'Recent folders');
 Check((Length(State.FavoriteFolders)=1) and (State.FavoriteFolders[0]=Path),'Favorite folder');
 Dialog:=TOptionsDialog.Create(F);
 try
  Start:=TSpinEdit(Dialog.FindComponent('SummaryStart'));
  Check((Start.MinValue=1) and (Start.Value=1),'Summary default');
  NumberBox:=TCheckBox(Dialog.FindComponent('SummaryNumber'));
  Check(NumberBox.Checked,'Number default'); NumberBox.Checked:=False;
  Check(not Start.Enabled and not Dialog.EditedOptions.SummaryNumber,'Disable numbering');
  NumberBox.Checked:=True;
  Start.Value:=4; Check(Dialog.EditedOptions.SummaryStart=4,'Summary start');
 finally Dialog.Free end;
 Auto:=TCheckBox(F.FindComponent('Autocomplete')); Suggestions:=TListBox(F.FindComponent('CompletionList'));
 Check(Abs(Auto.Top-Numbers.Top)<10,'Autocomplete wrapped'); Auto.Checked:=True; TCheckBox(F.FindComponent('AutomaticCalculation')).Checked:=False;
 Complete('@su','@summary'); Complete('@su','@sub'); Complete('@no','@nosub'); Complete('endf','endfor'); Complete('MyV','MyVariable');
 Complete('MP','MPa'); Complete('sig','sigma'); Complete('sq','sqrt'); Complete('si','sind');
 Auto.Checked:=False; Editor.CommandProcessor(ecChar,'a',nil); Check(not Suggestions.Visible,'Autocomplete off');
 TestSystem;
 Writeln('Qt workspace, F11, error navigation, history and favorites passed');
end.
