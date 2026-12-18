unit CalcCompletion;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Controls,StdCtrls,LCLType,SynEdit,SynEditTypes,SynEditKeyCmds,
 FunctionLibrary;
type
 TCalcCompletion=class(TListBox)
 private
  Source:TSynEdit;
  Toggle:TCheckBox;
  LibraryItems:TFunctionCatalog;
  Words,Names:TStringList;
  Anchor:TPoint;
  Prefix:string;
  IndexedRow:Integer; Typing:Boolean;
  procedure IndexNames(Row:Integer);
  procedure Suggest;
  procedure Accept(Sender:TObject);
  procedure Dismiss(Sender:TObject);
  procedure EditorStatus(Sender:TObject; Changes:TSynStatusChanges);
  procedure CommandHook(Sender:TObject; AfterProcessing:Boolean; var Handled:Boolean;
   var Command:TSynEditorCommand; var AChar:TUTF8Char; Data,HandlerData:Pointer);
 public
  constructor CreateFor(AOwner:TComponent; Editor:TSynEdit; Switch:TCheckBox; Catalog:TFunctionCatalog);
  destructor Destroy; override;
  procedure HandleKey(var Key:Word; Shift:TShiftState);
  procedure ResetIndex;
 end;
implementation
uses Math,StrUtils;
const
 Ident=['A'..'Z','a'..'z','_','0'..'9'];
 Vocabulary=
  '@summary @include @decimals @sub @nosub @symbology @check code source @contents @cover @line @newline @newpage varepsilon vartheta varphi varrho varsigma hidden size '+
  'if elseif else end endif for endfor while endwhile function endfunction switch case otherwise endswitch try catch end_try_catch assert return break continue disp printf fprintf true false '+
  'plot scatter stem stairs bar barh area hist errorbar semilogx semilogy loglog fplot tmparametric polar imagesc contour legend xlim ylim xunit yunit xscale yscale axis plotsize colorbar fill figure line grid hold title xlabel ylabel on off '+
  'abs acos acosd acot acotd acsc acscd all any asec asecd asin asind atan atan2 atan2d atand ceil cos cosd cot cotd csc cscd deg2rad diag eig exp eye floor inv length linspace ln log log10 logical max mean min mod numel ones rad2deg round sec secd setdiff sin sind sort sqrt sum tan tand transpose zeros '+
  'det rank rcond chol lu qr reshape find diff cumsum trapz cumtrapz interp1 std var median prctile sparse speye full fzero quadgk compan complex conj conv deconv imag norm poly polyder polyfit polyint polyout polyval polyvalm real roots '+
  'kg g mg tonne lb lbm oz slug ton_us ton_uk utm hyl m cm mm km um in inch ft yd mi mil thou s sec min h hr day N kN MN daN gf kgf tf tonf lbf ozf kip klbf Pa kPa MPa GPa bar mbar atm psi ksi psf ksf J kJ MJ ftlbf inlbf W kW MW hp cv Hz rad';
 Greek='alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu nu xi omicron pi rho sigma tau upsilon phi chi psi omega';

constructor TCalcCompletion.CreateFor(AOwner:TComponent; Editor:TSynEdit; Switch:TCheckBox; Catalog:TFunctionCatalog);
var S:string;
begin
 inherited Create(AOwner);
 Name:='CompletionList'; Visible:=False; TabStop:=False;
 Source:=Editor; Toggle:=Switch; LibraryItems:=Catalog; Parent:=Source.Parent;
 Words:=TStringList.Create; Words.CaseSensitive:=True; Words.Sorted:=True; Words.Duplicates:=dupIgnore;
 Names:=TStringList.Create; Names.CaseSensitive:=True; Names.Sorted:=True; Names.Duplicates:=dupIgnore;
 for S in Vocabulary.Split(' ') do Words.Add(S);
 for S in Greek.Split(' ') do begin Words.Add(S); Words.Add(UpCase(S[1])+Copy(S,2,MaxInt)) end;
 OnClick:=@Accept; Toggle.OnChange:=@Dismiss;
 Source.OnStatusChange:=@EditorStatus;
 Source.RegisterCommandHandler(@CommandHook,nil,[hcfPreExec,hcfFinish]);
end;

destructor TCalcCompletion.Destroy;
begin
 Source.UnregisterCommandHandler(@CommandHook); Source.OnStatusChange:=nil;
 Words.Free; Names.Free;
 inherited Destroy;
end;

procedure TCalcCompletion.Dismiss(Sender:TObject);
begin Hide end;

procedure TCalcCompletion.ResetIndex;
begin
 // Ordinary typing only changes the current line. The index contains preceding lines.
 if not Typing then IndexedRow:=0;
 Hide
end;

procedure TCalcCompletion.EditorStatus(Sender:TObject; Changes:TSynStatusChanges);
begin
 if Visible and ((Source.LogicalCaretXY.X<>Anchor.X) or (Source.LogicalCaretXY.Y<>Anchor.Y)
  or (scTopLine in Changes) or (scLeftChar in Changes)
  or ((scFocus in Changes) and not Source.Focused and not Focused)) then Hide;
end;

procedure TCalcCompletion.IndexNames(Row:Integer);
var I,J,K:Integer; S,LHS,Part:string;
 procedure AddName(const Text:string);
 var N:Integer;
 begin
  N:=1; while (N<=Length(Text)) and (Text[N] in Ident) do Inc(N);
  if (N>1) and not (Text[1] in ['0'..'9']) then Names.Add(Copy(Text,1,N-1));
 end;
begin
 if Row=IndexedRow then Exit;
 Names.Clear;
 for I:=0 to Row-2 do begin
  S:=Trim(Source.Lines[I]);
  if (S='') or (S[1] in ['%','#']) then Continue;
  if StartsStr('>>',S) then S:=TrimLeft(Copy(S,3,MaxInt));
  if StartsStr('for ',S) then S:=TrimLeft(Copy(S,5,MaxInt));
  J:=Pos('=',S);
  if StartsStr('function ',S) then begin
   if J=0 then J:=8;
   AddName(TrimLeft(Copy(S,J+1,MaxInt))); Continue
  end;
  if (J<2) or (Copy(S,J,2)='==') then Continue;
  LHS:=Trim(Copy(S,1,J-1)); if LHS='' then Continue;
  if (LHS[1]='[') and EndsStr(']',LHS) then begin
   for Part in Copy(LHS,2,Length(LHS)-2).Split([',',' ']) do AddName(Part);
  end else begin
   K:=1; while (K<=Length(LHS)) and (LHS[K] in Ident) do Inc(K);
   if (K>Length(LHS)) or (LHS[K]='(') then AddName(LHS);
  end;
 end;
 IndexedRow:=Row;
end;

procedure TCalcCompletion.Suggest;
var S,WordText:string; I,J,X,Y,H:Integer; Exact:Boolean; Found:TStringList;
 procedure Match(const Candidate:string);
 begin
  if (Length(Candidate)>Length(Prefix)) and StartsText(Prefix,Candidate)
   and (StartsStr(Prefix,Candidate)=Exact) and (Found.IndexOf(Candidate)<0) then Found.Add(Candidate);
 end;
begin
 Anchor:=Source.LogicalCaretXY;
 if (Anchor.Y<1) or (Anchor.Y>Source.Lines.Count) then Exit;
 S:=Source.Lines[Anchor.Y-1]; I:=Min(Anchor.X-1,Length(S)); J:=I;
 while (I>0) and (S[I] in Ident) do Dec(I);
 while (I<J) and (S[I+1] in ['0'..'9']) do Inc(I);
 if (I>0) and (S[I]='@') then Dec(I);
 Prefix:=Copy(S,I+1,J-I);
 if (Prefix='') or (Source.SelAvail) then begin Hide; Exit end;
 IndexNames(Anchor.Y);
 Found:=TStringList.Create;
 try
  Found.CaseSensitive:=True;
  for Exact:=True downto False do begin
   for WordText in Names do Match(WordText);
   for WordText in Words do Match(WordText);
   for I:=0 to LibraryItems.Entries.Count-1 do Match(TFunctionEntry(LibraryItems.Entries[I]).Name);
  end;
  if Found.Count=0 then begin Hide; Exit end;
  Items.Assign(Found); ItemIndex:=0; TopIndex:=0;
 finally Found.Free end;
 H:=Min(8,Items.Count)*Max(ItemHeight,20)+6;
 X:=EnsureRange(Source.CaretXPix,0,Max(0,Source.ClientWidth-240));
 Y:=Source.CaretYPix+Source.LineHeight;
 if Y+H>Source.ClientHeight then Y:=Max(0,Source.CaretYPix-H);
 SetBounds(Source.Left+X,Source.Top+Y,240,H); Show; BringToFront;
end;

procedure TCalcCompletion.Accept(Sender:TObject);
var Choice:string; P:TPoint;
begin
 if not Visible or (ItemIndex<0) then Exit;
 Choice:=Items[ItemIndex]; Hide; Source.SetFocus; P:=Source.LogicalCaretXY;
 if (P.X<>Anchor.X) or (P.Y<>Anchor.Y) then Exit;
 Source.BeginUndoBlock;
 try
  Source.BlockBegin:=Point(P.X-Length(Prefix),P.Y); Source.BlockEnd:=P;
  Source.SelText:=Choice;
 finally Source.EndUndoBlock end;
end;

procedure TCalcCompletion.HandleKey(var Key:Word; Shift:TShiftState);
begin
 if not Visible then Exit;
 if Shift<>[] then begin if ssCtrl in Shift then Hide; Exit end;
 case Key of
  VK_UP:ItemIndex:=Max(0,ItemIndex-1);
  VK_DOWN:ItemIndex:=Min(Items.Count-1,ItemIndex+1);
  VK_ESCAPE:Hide;
  VK_TAB:Accept(nil);
  else Exit;
 end;
 Key:=0;
end;

procedure TCalcCompletion.CommandHook(Sender:TObject; AfterProcessing:Boolean; var Handled:Boolean;
 var Command:TSynEditorCommand; var AChar:TUTF8Char; Data,HandlerData:Pointer);
begin
 if not Toggle.Checked then Exit;
 if not AfterProcessing then begin
  Typing:=((Command=ecChar) or ((Command=ecDeleteLastChar) and (Source.LogicalCaretXY.X>1))) and not Source.SelAvail;
  if Visible and (Command=ecTab) then begin Handled:=True; Accept(nil) end
  else Hide;
 end else begin
  Typing:=False;
  if (Command=ecChar) or (Command=ecDeleteLastChar) then Suggest;
 end;
end;
end.
