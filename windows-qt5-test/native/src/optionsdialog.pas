unit OptionsDialog;
{$mode objfpc}{$H+}
interface
uses SystemSettings,Classes,SysUtils,Forms,Controls,StdCtrls,ExtCtrls,ComCtrls,Graphics,Dialogs,Spin,DocumentOptions,CalcMetadata,MetadataDialog;
type
 TOptionsDialog=class(TForm)
 private
  LanguageCombo:TComboBox;
  KeyFields:array[TCommandId] of TEdit;
  procedure CaptureKey(Sender:TObject; var Key:Word; Shift:TShiftState);
  procedure ResetKeys(Sender:TObject);
 private
  DocEditor:TMetadataDialog; StyleList:TListBox; StylePaths:TStringList;
  SummaryNumber:TCheckBox; SummaryStart:TSpinEdit; Pages:TPageControl; MarginEdits:array[0..3]of TFloatSpinEdit;
  HeaderEdits:array[0..2]of TEdit; FooterEdits:array[0..1]of TEdit;
  ImageEdit:TEdit; ImagePosition:TComboBox; ImageWidth,ImageHeight:TFloatSpinEdit; HeaderRuleCheck,FooterRuleCheck:TCheckBox;
  StyleCombo,FamilyCombo:TComboBox; SizeEdit:TFloatSpinEdit; ColorEdit:TEdit; Sample:TLabel;
  FOptions:TDocumentOptions; CurrentStyle:TDocumentStyle; FLoadingOptions:Boolean; ErrorLabel:TLabel;
  procedure NumberChanged(Sender:TObject);
  procedure ApplyClick(Sender:TObject);
  procedure StyleChanged(Sender:TObject);
  procedure UpdateFontPreview(Sender:TObject);
  procedure ColorClick(Sender:TObject);
  procedure BrowseClick(Sender:TObject);
  procedure PresetAction(Sender:TObject);
  procedure RefreshStyles;
  procedure CaptureStyle;
  procedure ShowStyle(Style:TDocumentStyle);
 public
  Prefs:TSystemPrefs;
  procedure LoadSystem(const Value:TSystemPrefs);
 public
  DocumentDirectory:string;
  constructor Create(AOwner:TComponent); override;
  procedure LoadDocument(const M:TDocumentMetadata);
  function EditedDocument:TDocumentMetadata;
  destructor Destroy; override;
  procedure LoadOptions(const Options:TDocumentOptions);
  function EditedOptions:TDocumentOptions;
 end;
implementation
uses Menus,LCLType,LCLProc,InterfaceText,Math,OptionStyles,DarkControls;
constructor TOptionsDialog.Create(AOwner:TComponent);
var Cmd:TCommandId; Summary:TGroupBox; Tab:TTabSheet; Bottom:TPanel; Button:TButton; I,J:Integer; Style:TDocumentStyle; Child:TControl; Host:TScrollBox;
 function CaptionAt(Parent:TWinControl; const Text:string; X,Y,W:Integer):TLabel;
 begin Result:=TLabel.Create(Self); Result.Parent:=Parent; Result.AutoSize:=False; Result.SetBounds(X,Y,W,24); Result.Caption:=Text end;
 function EditAt(Parent:TWinControl; X,Y,W:Integer):TEdit;
 begin Result:=TEdit.Create(Self); Result.Parent:=Parent; Result.SetBounds(X,Y,W,29); Result.Anchors:=[akLeft,akTop,akRight] end;
 function SpinAt(Parent:TWinControl; X,Y,W:Integer; Minimum,Maximum,Step:Double):TFloatSpinEdit;
 begin Result:=TFloatSpinEdit.Create(Self); Result.Parent:=Parent; Result.SetBounds(X,Y,W,29); Result.DecimalPlaces:=1; Result.Increment:=Step; Result.MinValue:=Minimum; Result.MaxValue:=Maximum end;
 function NewTab(const Text:string):TTabSheet;
 begin
 Result:=TTabSheet.Create(Self); Result.PageControl:=Pages; Result.Caption:=Text;
 // Anchor baselines must use the real page dimensions, not TTabSheet's default190px.
 Result.SetBounds(0,0,Pages.ClientWidth-8,Pages.ClientHeight-30);
 end;
begin
 inherited CreateNew(AOwner); Caption:='Options'; Position:=poOwnerFormCenter; BorderStyle:=bsSizeable; ClientWidth:=820; ClientHeight:=630; Constraints.MinWidth:=760; Constraints.MinHeight:=650; Font.Name:='DejaVu Sans'; Font.Size:=10;
 Bottom:=TPanel.Create(Self); Bottom.Parent:=Self; Bottom.Align:=alBottom; Bottom.Height:=84; Bottom.Caption:=''; Bottom.BevelOuter:=bvNone; Bottom.SetBounds(0,ClientHeight-84,ClientWidth,84);
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Bottom; ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True; ErrorLabel.SetBounds(20,4,780,26); ErrorLabel.Anchors:=[akLeft,akTop,akRight]; ErrorLabel.Font.Color:=clMaroon;
 Button:=TButton.Create(Self); Button.Parent:=Bottom; Button.SetBounds(550,40,116,32); Button.Anchors:=[akTop,akRight]; Button.Caption:='Apply'; Button.Default:=True; Button.OnClick:=@ApplyClick;
 Button:=TButton.Create(Self); Button.Parent:=Bottom; Button.SetBounds(680,40,116,32); Button.Anchors:=[akTop,akRight]; Button.Caption:='Cancel'; Button.Cancel:=True; Button.ModalResult:=mrCancel;
 Pages:=TPageControl.Create(Self); Pages.Name:='OptionsPages'; Pages.Parent:=Self; Pages.Align:=alClient; Pages.BorderSpacing.Around:=16; Pages.SetBounds(16,16,ClientWidth-32,ClientHeight-116);
 Tab:=NewTab('Document');
 Host:=TScrollBox.Create(Self); Host.Parent:=Tab; Host.Align:=alClient; Host.BorderStyle:=bsNone;
 DocEditor:=TMetadataDialog.Create(Self);
 for J:=DocEditor.ControlCount-1 downto 0 do begin
 Child:=DocEditor.Controls[J]; if Child is TDarkCommand then Continue;
 Child.Parent:=Host;
 Child.Left:=Round(Child.Left*0.88); Child.Width:=Round(Child.Width*0.88);
 end;
 Tab:=NewTab('Styles');
 CaptionAt(Tab,'Saved presentation styles (document identity is kept separately)',20,20,650);
 StyleList:=TListBox.Create(Self); StyleList.Name:='SavedStyles'; StyleList.Parent:=Tab; StyleList.SetBounds(20,58,660,245); StyleList.Anchors:=[akLeft,akTop,akRight];
 StylePaths:=TStringList.Create;
 for J:=0 to 4 do begin
 Button:=TButton.Create(Self); Button.Parent:=Tab; Button.SetBounds(20+J*132,325,124,32); Button.Tag:=J; Button.OnClick:=@PresetAction;
 case J of 0:Button.Caption:='Save new…';1:Button.Caption:='Load';2:Button.Caption:='Update';3:Button.Caption:='Rename…';4:Button.Caption:='Delete' end;
 end;
 with CaptionAt(Tab,'Styles store layout and fonts as editable .calcstyle text files. Loading changes this dialog only until Apply is clicked. Logo and header images are copied into the editable styles folder and restored with the style.',20,385,660) do begin Height:=90; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 RefreshStyles;
 Tab:=NewTab('Page');
 CaptionAt(Tab,'Minimum page margins (mm)',20,22,480).Font.Style:=[fsBold];
 CaptionAt(Tab,'Top',20,72,110); MarginEdits[0]:=SpinAt(Tab,140,67,130,0,90,1);
 CaptionAt(Tab,'Bottom',360,72,110); MarginEdits[1]:=SpinAt(Tab,480,67,130,0,90,1);
 CaptionAt(Tab,'Left',20,122,110); MarginEdits[2]:=SpinAt(Tab,140,117,130,0,90,1);
 CaptionAt(Tab,'Right',360,122,110); MarginEdits[3]:=SpinAt(Tab,480,117,130,0,90,1);
 for I:=0 to 3 do MarginEdits[I].Name:='Margin'+IntToStr(I);
 Summary:=TGroupBox.Create(Self); Summary.Parent:=Tab; Summary.Caption:='Summary';
 Summary.SetBounds(20,163,590,78);
 SummaryNumber:=TCheckBox.Create(Self); SummaryNumber.Parent:=Summary; SummaryNumber.Name:='SummaryNumber';
 SummaryNumber.Caption:='Number'; SummaryNumber.SetBounds(14,12,130,26); SummaryNumber.OnChange:=@NumberChanged;
 CaptionAt(Summary,'Start at',205,14,90);
 SummaryStart:=TSpinEdit.Create(Self); SummaryStart.Parent:=Summary; SummaryStart.Name:='SummaryStart';
 SummaryStart.SetBounds(300,8,130,30); SummaryStart.MaxValue:=High(Integer); SummaryStart.MinValue:=1;
 SummaryStart.Hint:='First top-level heading number in the document and its contents'; SummaryStart.ShowHint:=True;
 with CaptionAt(Tab,'Space is reserved for configured headers and footers. Page orientation is selected above the preview.',20,258,720) do begin AutoSize:=False; Height:=58; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 with CaptionAt(Tab,'Options are stored in the current .calc document. They travel with Save as and remain editable as plain text.',20,316,720) do begin AutoSize:=False; Height:=64; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 Tab:=NewTab('Header');
 CaptionAt(Tab,'Up to three lines of text',20,18,500).Font.Style:=[fsBold];
 for I:=0 to 2 do begin CaptionAt(Tab,'Line '+IntToStr(I+1),20,58+I*42,90); HeaderEdits[I]:=EditAt(Tab,120,53+I*42,620); HeaderEdits[I].Name:='HeaderLine'+IntToStr(I+1) end;
 HeaderRuleCheck:=TCheckBox.Create(Self); HeaderRuleCheck.Parent:=Tab; HeaderRuleCheck.SetBounds(20,194,720,25); HeaderRuleCheck.Anchors:=[akLeft,akTop,akRight]; HeaderRuleCheck.Caption:='Separator line below the header';
 CaptionAt(Tab,'Image (relative to document folder)',20,239,500);
 ImageEdit:=EditAt(Tab,20,267,650); ImageEdit.Anchors:=[akLeft,akTop,akRight];
 Button:=TButton.Create(Self); Button.Parent:=Tab; Button.SetBounds(682,266,58,30); Button.Anchors:=[akTop,akRight]; Button.Caption:='…'; Button.OnClick:=@BrowseClick; Button.Hint:='Choose a header image from the document folder'; Button.ShowHint:=True;
 CaptionAt(Tab,'Image position',20,321,180); ImagePosition:=TComboBox.Create(Self); ImagePosition.Parent:=Tab; ImagePosition.SetBounds(210,316,250,29); ImagePosition.Style:=csDropDownList;
 ImagePosition.Items.Add(UIString('Left image / right text')); ImagePosition.Items.Add(UIString('Centered image / right text')); ImagePosition.Items.Add(UIString('Right image / left text'));
 CaptionAt(Tab,'Image width (mm)',20,369,180); ImageWidth:=SpinAt(Tab,210,364,130,5,120,1);
 CaptionAt(Tab,'Height (mm)',390,371,135); ImageHeight:=SpinAt(Tab,530,366,130,1,80,1); ImageHeight.Name:='HeaderImageHeight';
 with CaptionAt(Tab,'Images keep their proportions. Leave the image field empty for a text-only header.',20,417,720) do begin AutoSize:=False; Height:=40; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 Tab:=NewTab('Footer');
 CaptionAt(Tab,'Up to two lines of text',20,22,500).Font.Style:=[fsBold];
 for I:=0 to 1 do begin CaptionAt(Tab,'Line '+IntToStr(I+1),20,76+I*48,90); FooterEdits[I]:=EditAt(Tab,120,71+I*48,620); FooterEdits[I].Name:='FooterLine'+IntToStr(I+1) end;
 FooterRuleCheck:=TCheckBox.Create(Self); FooterRuleCheck.Parent:=Tab; FooterRuleCheck.SetBounds(20,186,720,25); FooterRuleCheck.Anchors:=[akLeft,akTop,akRight]; FooterRuleCheck.Caption:='Separator line above the footer';
 with CaptionAt(Tab,'Footer text is saved in the .calc file. Page numbering remains available in the rendered report.',20,246,720) do begin AutoSize:=False; Height:=56; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 Tab:=NewTab('Fonts');
 CaptionAt(Tab,'Element',20,24,160); StyleCombo:=TComboBox.Create(Self); StyleCombo.Name:='DocumentStyle'; StyleCombo.Parent:=Tab; StyleCombo.SetBounds(200,18,540,29); StyleCombo.Anchors:=[akLeft,akTop,akRight]; StyleCombo.Style:=csDropDownList; for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do StyleCombo.Items.Add(UIString(StyleLabels[Style])); StyleCombo.OnChange:=@StyleChanged;
 CaptionAt(Tab,'Font family',20,86,160); FamilyCombo:=TComboBox.Create(Self); FamilyCombo.Name:='StyleFamily'; FamilyCombo.Parent:=Tab; FamilyCombo.SetBounds(200,80,540,29); FamilyCombo.Anchors:=[akLeft,akTop,akRight]; FamilyCombo.Style:=csDropDown; FamilyCombo.Items.Assign(Screen.Fonts);
 FamilyCombo.Items.Insert(0,'New Computer Modern Math'); FamilyCombo.Items.Insert(0,'New Computer Modern'); FamilyCombo.OnChange:=@UpdateFontPreview;
 CaptionAt(Tab,'Size (pt)',20,146,160); SizeEdit:=SpinAt(Tab,200,140,130,6,72,0.5); SizeEdit.Name:='StyleSize'; SizeEdit.OnChange:=@UpdateFontPreview;
 CaptionAt(Tab,'Color (#RRGGBB)',20,206,170); ColorEdit:=EditAt(Tab,200,200,180); ColorEdit.Name:='StyleColor'; ColorEdit.Anchors:=[akLeft,akTop]; ColorEdit.OnChange:=@UpdateFontPreview;
 Button:=TButton.Create(Self); Button.Parent:=Tab; Button.SetBounds(394,199,138,30); Button.Caption:='Choose color…'; Button.OnClick:=@ColorClick;
 Sample:=CaptionAt(Tab,'The quick brown fox — 123.45',20,272,720); Sample.AutoSize:=False; Sample.Height:=76; Sample.Anchors:=[akLeft,akTop,akRight]; Sample.Layout:=tlCenter; Sample.Hint:='Some document fonts are available only in the PDF preview.'; Sample.ShowHint:=True;
 with CaptionAt(Tab,'Font families must be available to Typst. New Computer Modern Math is bundled and recommended for mathematics. A block opening such as >> size 16 scales mathematics and descriptions proportionally.',20,374,720) do begin AutoSize:=False; Height:=80; WordWrap:=True; Anchors:=[akLeft,akTop,akRight] end;
 Tab:=NewTab('System');
 CaptionAt(Tab,'Language',16,20,130);
 LanguageCombo:=TComboBox.Create(Self); LanguageCombo.Parent:=Tab; LanguageCombo.Name:='SystemLanguage';
 LanguageCombo.Style:=csDropDownList; LanguageCombo.SetBounds(154,14,265,30);
 for I:=Low(LanguageNames) to High(LanguageNames) do LanguageCombo.Items.Add(LanguageNames[I]);
 LanguageCombo.Items.Add('English / document language');
 Button:=TButton.Create(Self); Button.Parent:=Tab; Button.Caption:='Restore shortcuts'; Button.SetBounds(468,12,218,32); Button.OnClick:=@ResetKeys;
 CaptionAt(Tab,'Select a field and press the shortcut. Delete clears it.',16,57,680);
 for Cmd:=Low(Cmd) to High(Cmd) do begin
  I:=16+344*(Ord(Cmd) div 9); J:=90+39*(Ord(Cmd) mod 9);
  CaptionAt(Tab,CommandNames[Cmd],I,J+5,157);
  KeyFields[Cmd]:=TEdit.Create(Self);
  with KeyFields[Cmd] do begin
   Parent:=Tab; Tag:=Ord(Cmd); Name:='Shortcut'+IntToStr(Tag);
   SetBounds(I+160,J,164,30); ReadOnly:=True; OnKeyDown:=@CaptureKey
  end
 end;
 Prefs.Language:=-1; ResetKeys(nil);
 LoadOptions(DefaultDocumentOptions);
end;
procedure TOptionsDialog.LoadSystem(const Value:TSystemPrefs);
var Cmd:TCommandId;
begin
 Prefs:=Value;
 if Prefs.Language<0 then LanguageCombo.ItemIndex:=Length(LanguageCodes) else LanguageCombo.ItemIndex:=Prefs.Language;
 for Cmd:=Low(Cmd) to High(Cmd) do KeyFields[Cmd].Text:=ShortCutToText(Prefs.Keys[Cmd])
end;

procedure TOptionsDialog.ResetKeys(Sender:TObject);
begin
 Prefs.Keys:=DefaultKeys;
 if Assigned(Sender) then Prefs.Language:=LanguageCombo.ItemIndex;
 LoadSystem(Prefs)
end;

procedure TOptionsDialog.CaptureKey(Sender:TObject; var Key:Word; Shift:TShiftState);
var Cmd,Other:TCommandId; Value,K:Word;
begin
 if Key in [VK_TAB,VK_ESCAPE] then Exit;
 K:=Key; Key:=0;
 if K in [VK_SHIFT,VK_CONTROL,VK_MENU] then Exit;
 Cmd:=TCommandId(TEdit(Sender).Tag); ErrorLabel.Caption:='';
 Value:=Menus.ShortCut(K,Shift*[ssCtrl,ssShift,ssAlt]);
 if (K=VK_DELETE) and (Shift=[]) then Value:=0
 else begin
  if ((Shift*[ssCtrl,ssAlt]=[]) and not (K in [VK_F1..VK_F12])) or
     ((Shift=[ssCtrl]) and (K in [VK_UP,VK_DOWN,VK_A,VK_C,VK_X,VK_V,VK_Z,VK_Y])) or
     (K>255) or (ShortCutToText(Value)='') then begin
   ErrorLabel.Caption:=UIString('Use Ctrl, Alt or a function key. Editing shortcuts are reserved.'); Exit
  end;
  for Other:=Low(Other) to High(Other) do if (Other<>Cmd) and (Prefs.Keys[Other]=Value) then begin
   ErrorLabel.Caption:=UIString('Shortcut in use')+' — '+UIString(CommandNames[Other]); Exit
  end
 end;
 Prefs.Keys[Cmd]:=Value; KeyFields[Cmd].Text:=ShortCutToText(Value)
end;

procedure TOptionsDialog.CaptureStyle;
begin
 FOptions.Styles[CurrentStyle].Font:=Trim(FamilyCombo.Text); FOptions.Styles[CurrentStyle].Size:=SizeEdit.Value; FOptions.Styles[CurrentStyle].Color:=LowerCase(Trim(ColorEdit.Text));
end;
procedure TOptionsDialog.ShowStyle(Style:TDocumentStyle);
var I:Integer; Family:string;
begin
 FLoadingOptions:=True;
 try
 CurrentStyle:=Style; StyleCombo.ItemIndex:=Ord(Style); FamilyCombo.Items.BeginUpdate;
 try
 FamilyCombo.Items.Clear;
 if Style=dsMath then begin
 FamilyCombo.Items.Add('New Computer Modern Math');
 for I:=0 to Screen.Fonts.Count-1 do begin Family:=Screen.Fonts[I]; if (Pos('math',LowerCase(Family))>0) and (FamilyCombo.Items.IndexOf(Family)<0) then FamilyCombo.Items.Add(Family) end;
 FamilyCombo.Hint:='Choose an OpenType math font. New Computer Modern Math is bundled with the application.';
 end else begin
 FamilyCombo.Items.Assign(Screen.Fonts); if FamilyCombo.Items.IndexOf('New Computer Modern')<0 then FamilyCombo.Items.Insert(0,'New Computer Modern');
 FamilyCombo.Hint:='Select an installed font, or type a family available in the document renderer.';
 end;
 FamilyCombo.ShowHint:=True;
 finally FamilyCombo.Items.EndUpdate end;
 FamilyCombo.Text:=FOptions.Styles[Style].Font; SizeEdit.Value:=FOptions.Styles[Style].Size; ColorEdit.Text:=FOptions.Styles[Style].Color;
 finally FLoadingOptions:=False end;
 UpdateFontPreview(nil);
end;
procedure TOptionsDialog.StyleChanged(Sender:TObject);
begin if FLoadingOptions or (StyleCombo.ItemIndex<0) then Exit; CaptureStyle; ShowStyle(TDocumentStyle(StyleCombo.ItemIndex)) end;
procedure TOptionsDialog.UpdateFontPreview(Sender:TObject);
var V:TColor;
begin
 if FLoadingOptions then Exit; Sample.Font.Name:=FamilyCombo.Text; Sample.Font.Size:=Round(Min(SizeEdit.Value,28));
 try V:=StringToColor('$'+Copy(ColorEdit.Text,6,2)+Copy(ColorEdit.Text,4,2)+Copy(ColorEdit.Text,2,2)); Sample.Font.Color:=V except Sample.Font.Color:=clWindowText end;
end;
procedure TOptionsDialog.ColorClick(Sender:TObject);
var D:TColorDialog; C:TColor;
begin
 D:=TColorDialog.Create(Self);
 try D.Color:=Sample.Font.Color; if D.Execute then begin C:=ColorToRGB(D.Color); ColorEdit.Text:='#'+IntToHex(C and $FF,2)+IntToHex((C shr 8) and $FF,2)+IntToHex((C shr 16) and $FF,2) end finally D.Free end;
end;
procedure TOptionsDialog.BrowseClick(Sender:TObject);
var D:TOpenDialog; Root,Path:string;
begin
 if DocumentDirectory='' then begin MessageDlg('Choose a workspace folder first.',mtInformation,[mbOK],0); Exit end;
 Root:=IncludeTrailingPathDelimiter(ExpandFileName(DocumentDirectory)); D:=TOpenDialog.Create(Self);
 try D.Title:='Choose header image'; D.InitialDir:=Root; D.Filter:='Images|*.png;*.jpg;*.jpeg;*.svg|All files|*'; D.Options:=D.Options+[ofFileMustExist];
 if not D.Execute then Exit; Path:=ExpandFileName(D.FileName);
 if Copy(Path,1,Length(Root))<>Root then begin MessageDlg('Import or copy the image into the document folder first.',mtInformation,[mbOK],0); Exit end;
 ImageEdit.Text:=ExtractRelativePath(Root,Path);
 finally D.Free end;
end;
procedure TOptionsDialog.NumberChanged(Sender:TObject);
begin SummaryStart.Enabled:=SummaryNumber.Checked end;
procedure TOptionsDialog.LoadOptions(const Options:TDocumentOptions);
var I:Integer;
begin
 FLoadingOptions:=True; FOptions:=Options;
 try
 SummaryNumber.Checked:=Options.SummaryNumber; NumberChanged(nil);
 SummaryStart.Value:=Options.SummaryStart; MarginEdits[0].Value:=Options.MarginTop; MarginEdits[1].Value:=Options.MarginBottom; MarginEdits[2].Value:=Options.MarginLeft; MarginEdits[3].Value:=Options.MarginRight;
 for I:=0 to 2 do HeaderEdits[I].Text:=Options.HeaderLines[I]; for I:=0 to 1 do FooterEdits[I].Text:=Options.FooterLines[I];
 HeaderRuleCheck.Checked:=Options.HeaderRule; FooterRuleCheck.Checked:=Options.FooterRule;
 ImageEdit.Text:=Options.HeaderImage; ImageWidth.Value:=Options.HeaderImageWidth; ImageHeight.Value:=Options.HeaderImageHeight;
 case Options.HeaderImagePosition of 'center':ImagePosition.ItemIndex:=1; 'right':ImagePosition.ItemIndex:=2; else ImagePosition.ItemIndex:=0 end;
 finally FLoadingOptions:=False end;
 ShowStyle(dsBody);
end;
function TOptionsDialog.EditedOptions:TDocumentOptions;
var I:Integer;
begin
 CaptureStyle; Result:=FOptions; Result.SummaryNumber:=SummaryNumber.Checked; Result.SummaryStart:=SummaryStart.Value; Result.MarginTop:=MarginEdits[0].Value; Result.MarginBottom:=MarginEdits[1].Value; Result.MarginLeft:=MarginEdits[2].Value; Result.MarginRight:=MarginEdits[3].Value;
 for I:=0 to 2 do Result.HeaderLines[I]:=HeaderEdits[I].Text; for I:=0 to 1 do Result.FooterLines[I]:=FooterEdits[I].Text;
 Result.HeaderRule:=HeaderRuleCheck.Checked; Result.FooterRule:=FooterRuleCheck.Checked;
 Result.HeaderImage:=Trim(ImageEdit.Text); Result.HeaderImageWidth:=ImageWidth.Value; Result.HeaderImageHeight:=ImageHeight.Value;
 case ImagePosition.ItemIndex of 1:Result.HeaderImagePosition:='center'; 2:Result.HeaderImagePosition:='right'; else Result.HeaderImagePosition:='left' end;
 ValidateDocumentOptions(Result);
end;
procedure TOptionsDialog.ApplyClick(Sender:TObject);
var O:TDocumentOptions;
begin
 Prefs.Language:=LanguageCombo.ItemIndex; if Prefs.Language=Length(LanguageCodes) then Prefs.Language:=-1;
 try DocEditor.EditedMetadata; O:=EditedOptions; ValidateDocumentOptions(O); ErrorLabel.Caption:=''; ModalResult:=mrOK except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
destructor TOptionsDialog.Destroy;
begin StylePaths.Free; inherited end;
procedure TOptionsDialog.LoadDocument(const M:TDocumentMetadata);
begin DocEditor.DocumentDirectory:=DocumentDirectory; DocEditor.LoadMetadata(M) end;
function TOptionsDialog.EditedDocument:TDocumentMetadata;
begin Result:=DocEditor.EditedMetadata end;
procedure TOptionsDialog.RefreshStyles;
begin ListStyles(StyleList.Items,StylePaths) end;
procedure TOptionsDialog.PresetAction(Sender:TObject);
var PresetName,Path:string; Operation:Integer; M:TDocumentMetadata; O:TDocumentOptions;
begin
 try
 Operation:=TButton(Sender).Tag; Path:='';
 if StyleList.ItemIndex>=0 then Path:=StylePaths[StyleList.ItemIndex];
 if Operation=0 then begin
 PresetName:='New style'; if not InputQuery('Save style','Style name:',PresetName) then Exit;
 SaveDocumentStyle(PresetName,EditedOptions,EditedDocument,DocumentDirectory);
 end else begin
 if Path='' then raise Exception.Create('Select a saved style first.');
 case Operation of
 1:begin M:=EditedDocument; LoadDocumentStyle(Path,DocumentDirectory,O,M); LoadDocument(M); LoadOptions(O) end;
 2:SaveDocumentStyle(ChangeFileExt(ExtractFileName(Path),''),EditedOptions,EditedDocument,DocumentDirectory,Path);
 3:begin PresetName:=ChangeFileExt(ExtractFileName(Path),''); if not InputQuery('Rename style','Style name:',PresetName) then Exit; RenameStyle(Path,PresetName) end;
 4:if MessageDlg('Delete selected style?',mtConfirmation,[mbYes,mbNo],0)=mrYes then DeleteStyle(Path);
 end;
 end;
 RefreshStyles; ErrorLabel.Caption:='';
 except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
end.
