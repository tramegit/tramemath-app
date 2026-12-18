unit WorkspaceBrowser;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, LCLType, ImgList, Menus, Buttons;
type
 TPathEvent=procedure(Sender:TObject; const Path:string) of object;
 TFileActionEvent=procedure(Sender:TObject; const Path,ActionName:string) of object;
 TWorkspaceBrowser=class(TPanel)
 private
  UpButton,RefreshButton:TSpeedButton;
  FileMenu:TPopupMenu; ActionIcons:TImageList; ActionButtons:array[0..5] of TSpeedButton;
  FDirectory:string; PathEdit:TEdit; Icons:TImageList;
  procedure UpdateActions;
  procedure SelectionChanged(Sender:TObject; Node:TTreeNode);
  procedure ContextRequested(Sender:TObject; MousePos:TPoint; var Handled:Boolean);
  function FindNode(const Path:string):TTreeNode;
  procedure FilePopup(Sender:TObject);
  procedure FileAction(Sender:TObject);
  procedure AddChildren(Node:TTreeNode);
  procedure Expanding(Sender:TObject; Node:TTreeNode; var AllowExpansion:Boolean);
  procedure Activate(Sender:TObject);
  procedure TreeKey(Sender:TObject; var Key:Word; Shift:TShiftState);
  procedure PathKey(Sender:TObject; var Key:Word; Shift:TShiftState);
  procedure UpClick(Sender:TObject);
  procedure RefreshClick(Sender:TObject);
 public
  FavoriteButton:TSpeedButton;
  Tree:TTreeView;
  OnOpenFile,OnDirectoryRequest:TPathEvent;
  OnFileAction:TFileActionEvent;
  constructor Create(AOwner:TComponent); override;
  destructor Destroy; override;
  procedure RefreshIcons;
  procedure RefreshLanguage;
  procedure SetDirectory(const Path:string);
  procedure Refresh(const SelectedPath:string='');
  function ActionDirectory:string;
  procedure SelectPath(const Path:string);
  function NodePath(Node:TTreeNode):string;
  function FirstCalcFile:string;
  property Directory:string read FDirectory;
 end;
function NewWorkspaceFilePath(const Folder,FileName,RequiredExtension:string):string;
implementation
uses InterfaceText, WorkspaceFiles, StrUtils, UIIcons;
function NewWorkspaceFilePath(const Folder,FileName,RequiredExtension:string):string;
begin Result:=NewWorkspacePath(Folder,FileName,RequiredExtension) end;
const ActionNames:array[0..5] of string=('Open','Rename','Include','Delete','Create new folder','Import');
 ActionIDs:array[0..5] of string=('open','rename','include','delete','new_folder','import');
procedure TWorkspaceBrowser.RefreshLanguage;
var I:Integer;
begin
 for I:=0 to High(ActionNames) do begin
  ActionButtons[I].Hint:=UIString(ActionNames[I]);
  ActionButtons[I].AccessibleName:=ActionButtons[I].Hint;
  FileMenu.Items[I].Caption:=ActionButtons[I].Hint
 end
end;
procedure ActionGlyph(Bitmap:TBitmap; Index:Integer);
const Kinds:array[0..7] of Integer=(0,10,11,12,13,14,15,16);
begin DrawAppIcon(Bitmap,Kinds[Index],20) end;
constructor TWorkspaceBrowser.Create(AOwner:TComponent);
var Heading:TLabel; Bar:TPanel; Divider:TBevel; Bitmap:TBitmap; MenuItem:TMenuItem; I:Integer;
begin
 inherited; BevelOuter:=bvNone; Width:=250; Constraints.MinWidth:=250;
 ActionIcons:=TImageList.Create(Self); ActionIcons.Width:=20; ActionIcons.Height:=20;
 Bitmap:=TBitmap.Create; try for I:=0 to 7 do begin ActionGlyph(Bitmap,I); ActionIcons.Add(Bitmap,nil) end finally Bitmap.Free end;
 Heading:=TLabel.Create(Self); Heading.Parent:=Self; Heading.Align:=alTop; Heading.Caption:='Current Folder'; Heading.Height:=25; Heading.Top:=0;
 Bar:=TPanel.Create(Self); Bar.Parent:=Self; Bar.Align:=alTop; Bar.Height:=38; Bar.Top:=54; Bar.BevelOuter:=bvNone;
 UpButton:=TSpeedButton.Create(Self); UpButton.Parent:=Bar; UpButton.SetBounds(2,4,26,30); UpButton.Caption:=''; UpButton.Hint:='Up'; UpButton.AccessibleName:='Up'; UpButton.ShowHint:=True; UpButton.Flat:=True; ActionIcons.GetBitmap(6,UpButton.Glyph); UpButton.OnClick:=@UpClick;
 RefreshButton:=TSpeedButton.Create(Self); RefreshButton.Parent:=Bar; RefreshButton.SetBounds(29,4,26,30); RefreshButton.Caption:=''; RefreshButton.Hint:='Refresh'; RefreshButton.AccessibleName:='Refresh'; RefreshButton.ShowHint:=True; RefreshButton.Flat:=True; ActionIcons.GetBitmap(7,RefreshButton.Glyph); RefreshButton.OnClick:=@RefreshClick;
 FavoriteButton:=TSpeedButton.Create(Self); FavoriteButton.Parent:=Bar; FavoriteButton.Name:='FavoriteFolder';
 FavoriteButton.SetBounds(56,4,26,30); FavoriteButton.Flat:=True; FavoriteButton.Hint:='Add current folder to favorites';
 FavoriteButton.AccessibleName:=FavoriteButton.Hint; FavoriteButton.ShowHint:=True; DrawAppIcon(FavoriteButton.Glyph,26,20);
 Divider:=TBevel.Create(Self); Divider.Parent:=Bar; Divider.SetBounds(83,8,2,22); Divider.Shape:=bsLeftLine;
 for I:=0 to 5 do begin
 ActionButtons[I]:=TSpeedButton.Create(Self); ActionButtons[I].Parent:=Bar; ActionButtons[I].Name:='WorkspaceAction'+IntToStr(I); ActionButtons[I].SetBounds(87+I*27,4,27,30);
 ActionButtons[I].Caption:=''; ActionButtons[I].Hint:=ActionNames[I]; ActionButtons[I].AccessibleName:=ActionNames[I]; ActionButtons[I].ShowHint:=True; ActionButtons[I].Flat:=True; ActionButtons[I].Tag:=I; ActionIcons.GetBitmap(I,ActionButtons[I].Glyph); ActionButtons[I].OnClick:=@FileAction;
 end;
 PathEdit:=TEdit.Create(Self); PathEdit.Parent:=Self; PathEdit.Align:=alTop; PathEdit.Top:=Heading.Height; PathEdit.OnKeyDown:=@PathKey; PathEdit.Hint:='Enter a folder path and press Enter'; PathEdit.ShowHint:=True;
 Tree:=TTreeView.Create(Self); Tree.Parent:=Self; Tree.Align:=alClient; Tree.BorderStyle:=bsNone; Tree.ReadOnly:=True; Tree.ShowRoot:=True;
 Icons:=TImageList.Create(Self); Icons.Width:=16; Icons.Height:=16;
 Bitmap:=TBitmap.Create;
 try
 Bitmap.SetSize(16,16); Bitmap.Canvas.Brush.Color:=clFuchsia; Bitmap.Canvas.FillRect(0,0,16,16);
 Bitmap.Canvas.Brush.Color:=$7BC9F2; Bitmap.Canvas.Pen.Color:=$3688A3; Bitmap.Canvas.Rectangle(1,5,15,14); Bitmap.Canvas.Rectangle(2,2,8,6); Icons.AddMasked(Bitmap,clFuchsia);
 Bitmap.Canvas.Brush.Color:=clFuchsia; Bitmap.Canvas.FillRect(0,0,16,16); Bitmap.Canvas.Brush.Color:=clWhite; Bitmap.Canvas.Pen.Color:=$92643A; Bitmap.Canvas.Rectangle(3,1,13,15);
 Bitmap.Canvas.MoveTo(5,5); Bitmap.Canvas.LineTo(11,5); Bitmap.Canvas.MoveTo(5,8); Bitmap.Canvas.LineTo(11,8); Icons.AddMasked(Bitmap,clFuchsia);
 Bitmap.Canvas.Brush.Color:=clFuchsia; Bitmap.Canvas.FillRect(0,0,16,16);
 Bitmap.Canvas.Brush.Color:=clWhite; Bitmap.Canvas.Pen.Color:=$608040; Bitmap.Canvas.Rectangle(1,2,15,14);
 Bitmap.Canvas.MoveTo(2,12); Bitmap.Canvas.LineTo(6,7); Bitmap.Canvas.LineTo(9,10); Bitmap.Canvas.LineTo(12,6); Bitmap.Canvas.LineTo(14,12); Icons.AddMasked(Bitmap,clFuchsia);
 finally Bitmap.Free end;
 Tree.Images:=Icons; Tree.RightClickSelect:=True;
 FileMenu:=TPopupMenu.Create(Self); FileMenu.OnPopup:=@FilePopup; FileMenu.Images:=ActionIcons; Tree.PopupMenu:=FileMenu;
 for I:=0 to 5 do begin MenuItem:=TMenuItem.Create(FileMenu); MenuItem.Caption:=ActionNames[I]; MenuItem.ImageIndex:=I; MenuItem.Tag:=I; MenuItem.OnClick:=@FileAction; FileMenu.Items.Add(MenuItem) end;
 Tree.OnChange:=@SelectionChanged; Tree.OnContextPopup:=@ContextRequested;
 Tree.OnExpanding:=@Expanding; Tree.OnDblClick:=@Activate; Tree.OnKeyDown:=@TreeKey; UpdateActions;
end;
procedure TWorkspaceBrowser.RefreshIcons;
var I:Integer; B:TBitmap;
begin
 DrawAppIcon(FavoriteButton.Glyph,26,20);
 B:=TBitmap.Create;
 try
  for I:=0 to 7 do begin
   ActionGlyph(B,I); ActionIcons.Replace(I,B,nil);
   case I of
    6:UpButton.Glyph.Assign(B);
    7:RefreshButton.Glyph.Assign(B);
    else ActionButtons[I].Glyph.Assign(B);
   end;
  end;
 finally B.Free end;
end;
destructor TWorkspaceBrowser.Destroy;
begin Tree.OnChange:=nil; Tree.OnContextPopup:=nil; inherited end;
procedure TWorkspaceBrowser.UpdateActions;
var I:Integer; Path:string; IsFile,IsFolder,IsRoot,Available:Boolean;
begin
 Path:=NodePath(Tree.Selected); IsFile:=FileExists(Path) and SupportedWorkspaceFile(Path); IsFolder:=DirectoryExists(Path);
 IsRoot:=ExpandFileName(Path)=ExcludeTrailingPathDelimiter(FDirectory);
 for I:=0 to 5 do begin
 case I of
 0:Available:=IsFile or IsFolder;
 1:Available:=IsFile or (IsFolder and not IsRoot);
 3:Available:=IsFile or (IsFolder and not IsRoot and WorkspaceFolderEmpty(Path));
 2:Available:=IsFile;
 else Available:=DirectoryExists(ActionDirectory) end;
 ActionButtons[I].Enabled:=Available; FileMenu.Items[I].Visible:=True; FileMenu.Items[I].Enabled:=Available;
 end;
end;
procedure TWorkspaceBrowser.SelectionChanged(Sender:TObject; Node:TTreeNode);
begin UpdateActions end;
procedure TWorkspaceBrowser.ContextRequested(Sender:TObject; MousePos:TPoint; var Handled:Boolean);
var Node:TTreeNode;
begin
 Handled:=False;
 if (MousePos.X>=0) and (MousePos.Y>=0) then begin Node:=Tree.GetNodeAt(MousePos.X,MousePos.Y); if Node=nil then Node:=Tree.Items.GetFirstNode; Tree.Selected:=Node end;
 UpdateActions;
end;
procedure TWorkspaceBrowser.FilePopup(Sender:TObject);
begin UpdateActions end;
function TWorkspaceBrowser.ActionDirectory:string;
var Path:string;
begin Path:=NodePath(Tree.Selected); if DirectoryExists(Path) then Result:=Path else if FileExists(Path) then Result:=ExtractFileDir(Path) else Result:=FDirectory end;
procedure TWorkspaceBrowser.FileAction(Sender:TObject);
var Index:Integer; Path:string;
begin
 Index:=TComponent(Sender).Tag; if not (Index in [0..5]) then Exit;
 UpdateActions; if not ActionButtons[Index].Enabled then Exit;
 if Index in [4,5] then Path:=ActionDirectory else Path:=NodePath(Tree.Selected);
 if Assigned(OnFileAction) then OnFileAction(Self,Path,ActionIDs[Index]);
end;
function TWorkspaceBrowser.NodePath(Node:TTreeNode):string;
begin
 if Node=nil then Exit(''); if Node.Parent=nil then Result:=ExcludeTrailingPathDelimiter(FDirectory)
 else Result:=IncludeTrailingPathDelimiter(NodePath(Node.Parent))+Node.Text;
end;
procedure TWorkspaceBrowser.AddChildren(Node:TTreeNode);
var Folders,Files:TStringList; R:TSearchRec; Path:string; I:Integer; Child:TTreeNode;
begin
 Path:=IncludeTrailingPathDelimiter(NodePath(Node)); Folders:=TStringList.Create; Files:=TStringList.Create;
 try
 Folders.Sorted:=True; Files.Sorted:=True;
 if FindFirst(Path+'*',faAnyFile,R)=0 then begin
 repeat if (R.Name='.') or (R.Name='..') or ((R.Name<>'') and (R.Name[1]='.')) then Continue;
 if R.Attr and faDirectory<>0 then Folders.Add(R.Name) else if ((LowerCase(ExtractFileExt(R.Name))='.calc') or (LowerCase(ExtractFileExt(R.Name))='.png')) then Files.Add(R.Name);
 until FindNext(R)<>0; FindClose(R) end;
 for I:=0 to Folders.Count-1 do begin Child:=Tree.Items.AddChild(Node,Folders[I]); Child.ImageIndex:=0; Child.SelectedIndex:=0; Tree.Items.AddChild(Child,'...') end;
 for I:=0 to Files.Count-1 do begin Child:=Tree.Items.AddChild(Node,Files[I]); if LowerCase(ExtractFileExt(Files[I]))='.png' then Child.ImageIndex:=2 else Child.ImageIndex:=1; Child.SelectedIndex:=Child.ImageIndex end;
 finally Folders.Free; Files.Free end;
end;
procedure TWorkspaceBrowser.Expanding(Sender:TObject; Node:TTreeNode; var AllowExpansion:Boolean);
begin
 if (Node.GetFirstChild<>nil) and (Node.GetFirstChild.Text='...') then begin Node.DeleteChildren; AddChildren(Node) end;
 AllowExpansion:=True;
end;
procedure TWorkspaceBrowser.SetDirectory(const Path:string);
begin
 if not DirectoryExists(Path) then raise Exception.Create('Folder not found: '+Path);
 if FDirectory=IncludeTrailingPathDelimiter(ExpandFileName(Path)) then begin Refresh; Exit end;
 FDirectory:=IncludeTrailingPathDelimiter(ExpandFileName(Path)); Tree.Items.Clear; Refresh;
end;
function TWorkspaceBrowser.FindNode(const Path:string):TTreeNode;
var Relative,Part:string; ParentNode,Child:TTreeNode; P:Integer;
begin
 Result:=nil; ParentNode:=Tree.Items.GetFirstNode; if ParentNode=nil then Exit;
 if ExcludeTrailingPathDelimiter(ExpandFileName(Path))=ExcludeTrailingPathDelimiter(FDirectory) then Exit(ParentNode);
 if not StartsStr(FDirectory,ExpandFileName(Path)) then Exit;
 Relative:=Copy(ExpandFileName(Path),Length(FDirectory)+1,MaxInt);
 while Relative<>'' do begin
 P:=Pos(PathDelim,Relative); if P=0 then begin Part:=Relative; Relative:='' end else begin Part:=Copy(Relative,1,P-1); Delete(Relative,1,P) end;
 ParentNode.Expand(False); Child:=ParentNode.GetFirstChild;
 while (Child<>nil) and (Child.Text<>Part) do Child:=Child.GetNextSibling;
 if Child=nil then Exit; ParentNode:=Child;
 end;
 Result:=ParentNode;
end;
procedure TWorkspaceBrowser.SelectPath(const Path:string);
var Node:TTreeNode;
begin Node:=FindNode(Path); if Node<>nil then begin Tree.Selected:=Node; Node.MakeVisible end; UpdateActions end;
procedure TWorkspaceBrowser.Refresh(const SelectedPath:string);
var Root,Node:TTreeNode; Selected:string; Expanded:TStringList; I:Integer;
begin
 Selected:=SelectedPath; if Selected='' then Selected:=NodePath(Tree.Selected); Expanded:=TStringList.Create;
 Node:=Tree.Items.GetFirstNode; while Node<>nil do begin if Node.Expanded then Expanded.Add(NodePath(Node)); Node:=Node.GetNext end;
 Tree.Items.BeginUpdate;
 try
 Tree.Items.Clear; PathEdit.Text:=ExcludeTrailingPathDelimiter(FDirectory);
 Root:=Tree.Items.Add(nil,ExtractFileName(ExcludeTrailingPathDelimiter(FDirectory))); if Root.Text='' then Root.Text:=FDirectory;
 Root.ImageIndex:=0; Root.SelectedIndex:=0; AddChildren(Root); Root.Expand(False); Tree.Selected:=Root;
 for I:=0 to Expanded.Count-1 do begin Node:=FindNode(Expanded[I]); if Node<>nil then Node.Expand(False) end;
 SelectPath(Selected);
 finally Tree.Items.EndUpdate; Expanded.Free end;
 UpdateActions;
end;
procedure TWorkspaceBrowser.Activate(Sender:TObject);
var Path:string;
begin
 if (Tree.Selected=nil) or (Tree.Selected.Text='...') then Exit;
 Path:=NodePath(Tree.Selected);
 if DirectoryExists(Path) then begin if Assigned(OnDirectoryRequest) then OnDirectoryRequest(Self,Path) end
 else if FileExists(Path) and Assigned(OnOpenFile) then OnOpenFile(Self,Path);
end;
procedure TWorkspaceBrowser.TreeKey(Sender:TObject; var Key:Word; Shift:TShiftState);
begin
 if Key=VK_RETURN then begin Activate(Sender); Key:=0 end
 else if Key=VK_F2 then begin FileAction(ActionButtons[1]); Key:=0 end
 else if Key=VK_DELETE then begin FileAction(ActionButtons[3]); Key:=0 end
 else if (Key=VK_N) and (ssCtrl in Shift) and (ssShift in Shift) then begin FileAction(ActionButtons[4]); Key:=0 end
 else if (Key=VK_I) and (ssCtrl in Shift) then begin FileAction(ActionButtons[5]); Key:=0 end;
end;
procedure TWorkspaceBrowser.PathKey(Sender:TObject; var Key:Word; Shift:TShiftState);
begin if Key=VK_RETURN then begin if Assigned(OnDirectoryRequest) then OnDirectoryRequest(Self,ExpandFileName(PathEdit.Text)); Key:=0 end end;
procedure TWorkspaceBrowser.UpClick(Sender:TObject);
begin if Assigned(OnDirectoryRequest) then OnDirectoryRequest(Self,ExtractFileDir(ExcludeTrailingPathDelimiter(FDirectory))) end;
procedure TWorkspaceBrowser.RefreshClick(Sender:TObject);
begin Refresh end;
function TWorkspaceBrowser.FirstCalcFile:string;
var Node:TTreeNode;
begin
 Result:=''; Node:=Tree.Items.GetFirstNode; if Node=nil then Exit; Node:=Node.GetFirstChild;
 while Node<>nil do begin if FileExists(NodePath(Node)) and (LowerCase(ExtractFileExt(NodePath(Node)))='.calc') then Exit(NodePath(Node)); Node:=Node.GetNextSibling end;
end;
end.
