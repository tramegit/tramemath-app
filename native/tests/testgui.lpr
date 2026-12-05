program TestGUI;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Controls, Classes, SysUtils, Graphics,
 StdCtrls, ExtCtrls, MainForm, SynEdit, CalcHighlighter, ComCtrls, WorkspaceBrowser, Spin;
type
 TUIRunner=class
  Window:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer;
  procedure Tick(Sender:TObject);
 end;
var Runner:TUIRunner; Failed:Boolean=False;
procedure TUIRunner.Tick(Sender:TObject);
var Files:TTreeView; Options,Numbers,Dark:TCheckBox; Zoom:TComboBox; FitWidth,FitPage,ZoomIn,ZoomOut:TButton; PreviewArea:TScrollBox; PageImage:TImage; Browser:TWorkspaceBrowser; Editor:TSynEdit; Status:TLabel; Buttons:Integer; HasExit:Boolean; Pages:Integer; ExitButton:TDarkCommand;
 SinglePage:TCheckBox; PageNumber:TSpinEdit; EditorZoom:TComboBox; EditorIn,EditorOut,EditorReset:TButton; VisiblePages,I:Integer;
 OldWidth,OldFont:Integer; Original:string; Handled:Boolean; H:TCalcHighlighter; FoundDescription:Boolean; Node:TTreeNode; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
 procedure Visit(C:TControl);
 var I:Integer;
 begin
 if (C is TTreeView) and (C.Name<>'FunctionTree') then Files:=TTreeView(C);
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if (C is TCheckBox) and (Pos('Show numerical',C.Caption)=1) then Options:=TCheckBox(C);
 if (C is TCheckBox) and (C.Caption='Line numbers') then Numbers:=TCheckBox(C);
 if (C is TCheckBox) and (C.Caption='Editor dark mode') then Dark:=TCheckBox(C);
 if (C is TComboBox) and (C.Name='PreviewZoom') then Zoom:=TComboBox(C);
 if (C is TComboBox) and (C.Name='EditorZoom') then EditorZoom:=TComboBox(C);
 if (C is TCheckBox) and (C.Name='SinglePage') then SinglePage:=TCheckBox(C);
 if (C is TSpinEdit) and (C.Name='PreviewPage') then PageNumber:=TSpinEdit(C);
 if C is TScrollBox then PreviewArea:=TScrollBox(C);
 if (C is TImage) and (PageImage=nil) then PageImage:=TImage(C);
 if C is TButton then begin case C.Caption of 'Fit Width':FitWidth:=TButton(C); 'Fit Page':FitPage:=TButton(C) end; case C.Name of 'PreviewZoomIn':ZoomIn:=TButton(C); 'PreviewZoomOut':ZoomOut:=TButton(C); 'EditorZoomIn':EditorIn:=TButton(C); 'EditorZoomOut':EditorOut:=TButton(C); 'EditorZoomReset':EditorReset:=TButton(C) end end;
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)>0) then Status:=TLabel(C);
 if C is TDarkCommand then begin Inc(Buttons); if C.Caption='Close' then begin HasExit:=True; ExitButton:=TDarkCommand(C) end end;
 if C is TImage then if not TImage(C).Picture.Graphic.Empty then Inc(Pages);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
 end;
begin
 try
 if GetTickCount64-Started>30000 then raise Exception.Create('Sem prévia após 30 segundos');
 SinglePage:=nil; PageNumber:=nil; EditorZoom:=nil; EditorIn:=nil; EditorOut:=nil; EditorReset:=nil; Numbers:=nil; Dark:=nil; Zoom:=nil; FitWidth:=nil; FitPage:=nil; ZoomIn:=nil; ZoomOut:=nil; PageImage:=nil; PreviewArea:=nil; Files:=nil; Options:=nil; Browser:=nil; Editor:=nil; Status:=nil; Buttons:=0; HasExit:=False; Pages:=0; ExitButton:=nil; Visit(Window);
 if not Assigned(Status) then Exit;
 if Application.Icon.Empty or (Application.Icon.Count<7) then raise Exception.Create('Embedded application icon missing or incomplete');
 if Window.Icon.Empty or (Window.Icon.Count<>Application.Icon.Count) then raise Exception.Create('Main window icon was not assigned');
 Timer.Enabled:=False;
 if (Files=nil) or (Editor=nil) then raise Exception.Create('Painéis ausentes');
 if Files.ClientToScreen(Point(Files.Width,0)).X>Editor.ClientToScreen(Point(0,0)).X then raise Exception.Create('Arquivos não estão à esquerda do editor');
 if ColorToRGB(Editor.Color)<>ColorToRGB(clWindow) then raise Exception.Create('Editor must use the standard window color');
 if (Options=nil) or (Browser=nil) then raise Exception.Create('Options panel or folder browser missing');
 if Pages=0 then raise Exception.Create('Prévia sem páginas');
 if (Buttons<>14) or not HasExit then raise Exception.Create('Comandos incompletos');
 if Stage=0 then begin
 if (Numbers=nil) or (Dark=nil) or (Zoom=nil) or (FitWidth=nil) or (FitPage=nil) then raise Exception.Create('Missing view controls');
 Original:=Editor.Text;
 Numbers.Checked:=False; if Editor.Gutter.Visible then raise Exception.Create('Line numbers were not hidden');
 Numbers.Checked:=True; if not Editor.Gutter.Visible then raise Exception.Create('Line numbers were not restored');
 OldFont:=Editor.Font.Size; Handled:=False; Editor.OnMouseWheel(Editor,[ssShift],120,Point(0,0),Handled);
 if Handled or (Editor.Font.Size<>OldFont) then raise Exception.Create('Shift+wheel still zooms the editor');
 Editor.OnMouseWheel(Editor,[ssCtrl],120,Point(0,0),Handled);
 if not Handled or (Editor.Font.Size<>OldFont+1) then raise Exception.Create('Ctrl+wheel did not zoom the editor');
 Editor.OnMouseWheel(Editor,[ssCtrl],-120,Point(0,0),Handled);
 EditorIn.Click; if Editor.Font.Size<>OldFont+1 then raise Exception.Create('Editor zoom button failed'); EditorOut.Click;
 EditorZoom.Text:='16 pt'; EditorZoom.OnSelect(EditorZoom); if Editor.Font.Size<>16 then raise Exception.Create('Editor size selector failed');
 EditorZoom.Text:='6 pt'; EditorZoom.OnSelect(EditorZoom); Editor.OnMouseWheel(Editor,[ssCtrl],-120,Point(0,0),Handled); if Editor.Font.Size<>6 then raise Exception.Create('Editor minimum zoom failed');
 EditorZoom.Text:='40 pt'; EditorZoom.OnSelect(EditorZoom); Editor.OnMouseWheel(Editor,[ssCtrl],120,Point(0,0),Handled); if Editor.Font.Size<>40 then raise Exception.Create('Editor maximum zoom failed');
 EditorReset.Click; if Editor.Font.Size<>11 then raise Exception.Create('Editor reset failed');
 OldWidth:=PageImage.Width; ZoomIn.Click; if PageImage.Width<=OldWidth then raise Exception.Create('Preview zoom in failed');
 ZoomOut.Click; Zoom.Text:='150%'; Zoom.OnSelect(Zoom);
 if Abs(PageImage.Width-Round(PageImage.Picture.Width*1.5*Screen.PixelsPerInch/144))>2 then raise Exception.Create('Percentage zoom is incorrect');
 FitPage.Click; if PageImage.Height>PreviewArea.ClientHeight then raise Exception.Create('Fit Page exceeds viewport');
 FitWidth.Click; if Abs(PageImage.Width-(PreviewArea.ClientWidth-40))>2 then raise Exception.Create('Fit Width does not follow viewport');
 Dark.Checked:=True; if Editor.Color<>clBlack then raise Exception.Create('Editor dark mode failed');
 Window.Invalidate; Application.ProcessMessages; Window.Repaint;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-editor-dark.png') finally PNG.Free; Bitmap.Free end;
 Dark.Checked:=False;
 if Editor.Text<>Original then raise Exception.Create('View options changed the source');
 H:=TCalcHighlighter.Create(nil);
 try
 H.SetRange(Pointer(1)); H.SetLine('a=200 % bags of flour',1); FoundDescription:=False;
 while not H.GetEol do begin if H.GetTokenKind=Ord(ctDescription) then begin FoundDescription:=True; if H.GetTokenAttribute.Foreground<>$006400 then raise Exception.Create('Description is not dark green') end; H.Next end;
 if not FoundDescription then raise Exception.Create('Description was not highlighted');
 H.SetRange(Pointer(1)); H.SetLine('a=2 % m % length',1); FoundDescription:=False;
 while not H.GetEol do begin if H.GetTokenKind=Ord(ctDescription) then FoundDescription:=True; H.Next end;
 if not FoundDescription then raise Exception.Create('Second-percent description missing');
 H.SetRange(Pointer(0)); H.SetLine('Text >> 2m % room area << more',1); FoundDescription:=False;
 while not H.GetEol do begin if H.GetTokenKind=Ord(ctDescription) then FoundDescription:=True; H.Next end;
 if not FoundDescription or (H.GetRange<>nil) then raise Exception.Create('Inline highlighting range is incorrect');
 finally H.Free end;
 end;
 if Stage=0 then begin
 if (SinglePage=nil) or (PageNumber=nil) then raise Exception.Create('Page navigation controls missing');
 Node:=Files.Items.GetFirstNode.GetFirstChild;
 while (Node<>nil) and (LowerCase(ExtractFileExt(Node.Text))<>'.calc') do Node:=Node.GetNextSibling;
 Files.Selected:=Node; Files.PopupMenu.OnPopup(Files.PopupMenu);
 for I:=0 to 3 do if not Files.PopupMenu.Items[I].Visible then raise Exception.Create('CALC context action missing');
 if Pages>1 then begin PageNumber.Value:=2; SinglePage.Checked:=True; VisiblePages:=0;
 for I:=0 to PreviewArea.ControlCount-1 do if PreviewArea.Controls[I].Visible then begin Inc(VisiblePages); if PreviewArea.Controls[I].Tag<>2 then raise Exception.Create('Wrong page selected') end;
 if VisiblePages<>1 then raise Exception.Create('Single page mode did not hide other pages'); end;
 Node:=Files.Items.GetFirstNode.GetFirstChild;
 while Node<>nil do begin
 if DirectoryExists(Browser.NodePath(Node)) then begin Node.Expand(False); if Node.GetFirstChild=nil then raise Exception.Create('Folder expansion did not load children') end;
 Node:=Node.GetNextSibling;
 end;
 end;
 Window.Invalidate; Application.ProcessMessages; Window.Repaint;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-ui.png') finally PNG.Free; Bitmap.Free end;
 if Stage=0 then begin
 if not Options.Checked then raise Exception.Create('Substitution should be enabled by default');
 Options.Checked:=False; Stage:=1; Timer.Enabled:=True;
 end else if Stage=1 then begin
 if Pages>1 then begin if PageNumber.Value<>2 then raise Exception.Create('Selected page was lost after rendering'); for I:=0 to PreviewArea.ControlCount-1 do if PreviewArea.Controls[I].Visible and (PreviewArea.Controls[I].Tag<>2) then raise Exception.Create('Rendered preview returned to a different page') end;
 if DirectoryExists(Browser.Directory+'subfolder') then begin
 Browser.OnDirectoryRequest(Browser,Browser.Directory+'subfolder');
 if ExtractFileName(ExcludeTrailingPathDelimiter(Browser.Directory))<>'subfolder' then raise Exception.Create('Directory navigation failed');
 Browser.OnOpenFile(Browser,Browser.Directory+'child.calc'); Stage:=2; Timer.Enabled:=True;
 end else begin WriteLn('GUI option toggle and preview passed'); ExitButton.Click end;
 end else begin
 if Options.Checked then raise Exception.Create('Substitution checkbox did not change');
 WriteLn('GUI: syntax colors, editor theme, line numbers, Ctrl+wheel, editor zoom controls, fixed-page preview, CALC context menu, embedded application/window icon, preview zoom/fit, tree navigation and rendering passed'); ExitButton.Click;
 end;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
begin
 Application.Initialize; 
 Runner:=TUIRunner.Create;
 Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=200; Runner.Timer.OnTimer:=@Runner.Tick; Runner.Started:=GetTickCount64;
 Application.Run;
 Runner.Timer.Free; Runner.Free;
 if Failed then Halt(1);
end.
