{
 ***************************************************************************
 *   ... (licenza invariata) ...
 ***************************************************************************
}
unit AskCompNameDlg;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, TypInfo,
  // LCL
  LCLType, Forms, Controls, Dialogs, StdCtrls, ButtonPanel, ExtCtrls,
  // LazUtils
  LazStringUtils, LazFileUtils,
  // IdeIntf
  IdeIntfStrConsts, PropEdits,
  // IdeConfig
  IDEProcs, LazConf,
  // IDE
  LazarusIDEStrConsts;

type

  { TAskCompNameDialog }

  TAskCompNameDialog = class(TForm)
    PrefixButton: TButton;
    ButtonPanel1: TButtonPanel;
    TextMemo: TMemo;
    InfoPanel: TPanel;
    TextLabel: TLabel;
    NameEdit: TEdit;
    NameLabel: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure NameEditChange(Sender: TObject);
    procedure NameEditEnter(Sender: TObject);
    procedure PrefixButtonClick(Sender: TObject);
    procedure TextMemoEnter(Sender: TObject);
  private
    FPrefixFileName: string;
    FListPrefix: TStringList;
    FLookupRoot: TComponent;
    FNewComponent: TComponent;
    FNewTextPropertyName: string;
    function GetNewText: string;
    function GetNewTextEnabled: Boolean;
    function GetNewName: TComponentName;
    procedure SetNewComponent(const ANewComponent: TComponent);
    function GetPrefixComponent: string;
    function AskPrefixComponent(const AClassName, ADefault: string): string;
  public
    function IsValidName(AName: TComponentName; out ErrorMsg: string): Boolean;
    property LookupRoot: TComponent read FLookupRoot write FLookupRoot;
    property NewName: TComponentName read GetNewName;
    property NewText: string read GetNewText;
    property NewTextPropertyName: string read FNewTextPropertyName;
    property NewTextEnabled: Boolean read GetNewTextEnabled;
    property NewComponent: TComponent read FNewComponent write SetNewComponent;
  end;

  TAskCompNameDialogResult = record
    NameChanged: Boolean;
    TextChanged: Boolean;
    TextPropertyName: string;

    function Changed: Boolean;
  end;

function ShowComponentNameDialog(ALookupRoot: TComponent; ANewComponent: TComponent): TAskCompNameDialogResult;

implementation

{$R *.lfm}

{ Helper: verifica se AName inizia con APrefix (case-insensitive) }
function StartsWithPrefix(const AName, APrefix: string): Boolean;
begin
  Result := (APrefix <> '') and
            (Length(AName) >= Length(APrefix)) and
            (SysUtils.CompareText(Copy(AName, 1, Length(APrefix)), APrefix) = 0);
end;

function TryGetComponentText(AComponent: TComponent; out AText, ATextPropertyName: string): Boolean;
var
  PInfo: PPropInfo;
  Lines: TObject;
const
  StringProperties: array[0..1] of string = ('Caption', 'Text');
  TStringsProperties: array[0..3] of string = ('Lines', 'Items', 'SQL', 'Script');
begin
  for ATextPropertyName in StringProperties do
  begin
    PInfo := GetPropInfo(AComponent, ATextPropertyName);
    Result := (PInfo <> nil) and (PInfo^.SetProc <> nil) and
              (PInfo^.PropType^.Kind in [tkSString, tkLString, tkAString, tkWString]);
    if Result then
    begin
      AText := GetPropValue(AComponent, PInfo, True);
      Exit;
    end;
  end;

  for ATextPropertyName in TStringsProperties do
  begin
    PInfo := GetPropInfo(AComponent, ATextPropertyName);
    Result := (PInfo <> nil) and (PInfo^.SetProc <> nil) and
              (PInfo^.PropType^.Kind in [tkClass]);
    if Result then
    begin
      Lines := GetObjectProp(AComponent, PInfo);
      Result := Lines is TStrings;
      if Result then
      begin
        AText := TStrings(Lines).Text;
        Exit;
      end;
    end;
  end;

  ATextPropertyName := '';
  AText := '';
  Result := False;
end;

procedure SetComponentText(AComponent: TComponent; AText, ATextPropertyName: string);
var
  PInfo: PPropInfo;
  Obj: TObject;
  StrL: TStringList;
begin
  PInfo := GetPropInfo(AComponent, ATextPropertyName);
  case PInfo^.PropType^.Kind of
    tkSString, tkLString, tkAString, tkWString:
    begin
      while (AText <> '') and (AText[Length(AText)] in [#13, #10]) do
        SetLength(AText, Length(AText) - 1);
      SetPropValue(AComponent, PInfo, AText);
    end;
    tkClass:
    begin
      Obj := GetObjectProp(AComponent, PInfo);
      if Obj is TStrings then
      begin
        StrL := TStringList.Create;
        try
          StrL.Text := AText;
          SetObjectProp(AComponent, PInfo, StrL);
        finally
          StrL.Free;
        end;
      end
      else
        raise Exception.CreateFmt('Unhandled object %s', [Obj.ClassName]);
    end;
  else
    raise Exception.CreateFmt('Unhandled property type %d', [PInfo^.PropType^.Kind]);
  end;
end;

function ShowComponentNameDialog(ALookupRoot: TComponent; ANewComponent: TComponent): TAskCompNameDialogResult;
var
  OldName: TComponentName;
  OldText: string;
begin
  Result := Default(TAskCompNameDialogResult);
  with TAskCompNameDialog.Create(nil) do
  try
    LookupRoot := ALookupRoot;
    NewComponent := ANewComponent;
    OldName := NewName;
    OldText := NewText;
    NameEditChange(NameEdit);
    if ShowModal = mrOk then
    begin
      if OldName <> NewName then
      begin
        Result.NameChanged := True;
        ANewComponent.Name := NewName;
      end;
      if NewTextEnabled and (OldText <> NewText) then
      begin
        Result.TextChanged := True;
        Result.TextPropertyName := NewTextPropertyName;
        SetComponentText(ANewComponent, NewText, NewTextPropertyName);
      end;
    end;
  finally
    Free;
  end;
end;

{ TAskCompNameDialogResult }

function TAskCompNameDialogResult.Changed: Boolean;
begin
  Result := NameChanged or TextChanged;
end;

{ TAskCompNameDialog }

procedure TAskCompNameDialog.FormCreate(Sender: TObject);
begin
  FPrefixFileName := AppendPathDelim(GetPrimaryConfigPath) + 'ComponentsPrefix.txt';
  FListPrefix := TStringList.Create;
  FListPrefix.NameValueSeparator := '=';
  if FileExists(FPrefixFileName) then
  try
    FListPrefix.LoadFromFile(FPrefixFileName);
  except
    // file corrotto o illeggibile: si riparte da lista vuota
    FListPrefix.Clear;
  end;

  Caption := lisChooseNameAndText;
  NameLabel.Caption := lisChooseANameForTheComponent;
  NameEdit.Hint := lisTheComponentNameMustBeUniqueInAllComponentsOnTheFo;
  TextLabel.Caption := Format(lisProperty, ['Caption']);
  ButtonPanel1.OKButton.Caption := lisOk;
  ButtonPanel1.CancelButton.Caption := lisCancel;
  ButtonPanel1.OKButton.Enabled := False;
end;

procedure TAskCompNameDialog.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FListPrefix);
end;

procedure TAskCompNameDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    if ButtonPanel1.OKButton.Enabled then
      ButtonPanel1.OKButton.Click;
  end;
end;

function TAskCompNameDialog.GetNewText: string;
begin
  Result := TextMemo.Text;
end;

function TAskCompNameDialog.GetNewTextEnabled: Boolean;
begin
  Result := TextMemo.Enabled;
end;

procedure TAskCompNameDialog.NameEditChange(Sender: TObject);
var
  Ok: Boolean;
  ErrorMsg: string;
begin
  Ok := IsValidName(NameEdit.Text, ErrorMsg);
  ButtonPanel1.OKButton.Enabled := Ok;
  InfoPanel.Caption := ErrorMsg;
  InfoPanel.Visible := not Ok;
end;

procedure TAskCompNameDialog.NameEditEnter(Sender: TObject);
var
  Prefix: string;
begin
  Prefix := GetPrefixComponent;
  NameEdit.SelectAll;
  if (Prefix <> '') and StartsWithPrefix(NameEdit.Text, Prefix) then
  begin
    NameEdit.SelStart := Length(Prefix);
    NameEdit.SelLength := Length(NameEdit.Text) - Length(Prefix);
  end;
end;

procedure TAskCompNameDialog.PrefixButtonClick(Sender: TObject);
var
  PrefixOld, PrefixNew, NameComponent, Suffix: string;
begin
  PrefixOld := GetPrefixComponent;
  PrefixNew := AskPrefixComponent(FNewComponent.ClassName, PrefixOld);
  if PrefixNew = '' then Exit;

  NameComponent := NameEdit.Text;

  // rimuovi il vecchio prefisso solo se è effettivamente all'inizio (case-insensitive)
  if (PrefixOld <> '') and StartsWithPrefix(NameComponent, PrefixOld) then
    Suffix := Copy(NameComponent, Length(PrefixOld) + 1, MaxInt)
  else
    Suffix := NameComponent;

  NameEdit.Text := PrefixNew + Suffix;
  NameEdit.SetFocus;
  NameEditChange(nil);
end;

function TAskCompNameDialog.GetNewName: TComponentName;
begin
  Result := NameEdit.Text;
end;

function TAskCompNameDialog.GetPrefixComponent: string;
begin
  Result := '';
  if (FNewComponent <> nil) and (FListPrefix <> nil) then
  begin
    if FListPrefix.IndexOfName(FNewComponent.ClassName) > -1 then
      Result := FListPrefix.Values[FNewComponent.ClassName];
  end;
end;

function TAskCompNameDialog.AskPrefixComponent(const AClassName, ADefault: string): string;
var
  Value: string;
begin
  Result := '';
  if FListPrefix = nil then Exit;

  Value := ADefault;
  if Value = '' then
    Value := AClassName;

  repeat
    if not InputQuery('Change Prefix: ' + AClassName, 'Prefix:', Value) then
      Exit; // annullato: nessuna modifica

    Value := Value.Trim;
    if Value = '' then
      Application.MessageBox('The prefix cannot be empty!',
        PChar(Application.Title), MB_OK + MB_ICONSTOP);
  until Value <> '';

  FListPrefix.Values[AClassName] := Value;
  try
    FListPrefix.SaveToFile(FPrefixFileName);
  except
    // non bloccare la UI se il file non è scrivibile
  end;

  Result := Value;
end;

procedure TAskCompNameDialog.SetNewComponent(const ANewComponent: TComponent);
var
  ReadText: string;
  PrefixName: string;
begin
  if FNewComponent = ANewComponent then Exit;

  FNewComponent := ANewComponent;
  if FNewComponent = nil then
  begin
    NameEdit.Text := '';
    TextMemo.Text := '';
    TextMemo.Enabled := False;
    TextLabel.Enabled := False;
    Exit;
  end;

  // applica automaticamente il prefisso memorizzato (se esiste), senza chiedere
  PrefixName := FNewComponent.Name;
  if (GetPrefixComponent <> '') and (not StartsWithPrefix(PrefixName, GetPrefixComponent)) then
    PrefixName := GetPrefixComponent + PrefixName;

  NameEdit.Text := PrefixName;
  NameEditChange(nil);

  TextMemo.Enabled := TryGetComponentText(FNewComponent, ReadText, FNewTextPropertyName);
  TextLabel.Enabled := TextMemo.Enabled;
  if TextMemo.Enabled then
  begin
    TextMemo.Text := ReadText;
    TextLabel.Caption := Format(lisProperty, [FNewTextPropertyName]);
  end
  else
    TextMemo.Text := '';
end;

procedure TAskCompNameDialog.TextMemoEnter(Sender: TObject);
begin
  TextMemo.SelectAll;
end;

function TAskCompNameDialog.IsValidName(AName: TComponentName; out ErrorMsg: string): Boolean;
var
  ConflictComponent: TComponent;
begin
  Result := False;
  if (AName = '') then
  begin
    ErrorMsg := lisEmpty;
    Exit;
  end;
  try
    CheckCompNameValidity(AName);
    if (FLookupRoot <> nil) then
    begin
      ConflictComponent := FLookupRoot.FindComponent(AName);
      if (ConflictComponent <> nil) and (ConflictComponent <> NewComponent) then
      begin
        ErrorMsg := lisThereIsAlreadyAComponentWithThisName;
        Exit;
      end;
      if FLookupRoot <> FNewComponent then
      begin
        if SysUtils.CompareText(AName, FLookupRoot.Name) = 0 then
        begin
          ErrorMsg := lisTheOwnerHasThisName;
          Exit;
        end;
        if SysUtils.CompareText(AName, FLookupRoot.ClassName) = 0 then
        begin
          ErrorMsg := lisTheOwnerClassHasThisName;
          Exit;
        end;
      end;
      if SysUtils.CompareText(AName, GetClassUnitName(FLookupRoot.ClassType)) = 0 then
      begin
        ErrorMsg := lisTheUnitHasThisName;
        Exit;
      end;
    end;
    ErrorMsg := '';
    Result := True;
  except
    on E: Exception do
      ErrorMsg := E.Message;
  end;
end;

end.