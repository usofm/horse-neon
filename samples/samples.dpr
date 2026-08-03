program samples;

{$APPTYPE CONSOLE}

uses
  Horse,
  Horse.Neon,
  Neon.Core.Persistence,
  Neon.Core.Persistence.JSON,
  Neon.Core.Serializers.DB,
  Neon.Core.Types,
  Neon.Core.Attributes,
  System.SysUtils,
  System.Rtti,
  System.JSON,
  Data.DB,
  Datasnap.DBClient,
  FireDAC.Comp.Client;

type
  TUser = class
  private
    FId: Integer;
    FName: string;
    FEmail: string;
  published
    property Id: Integer read FId write FId;
    property Name: string read FName write FName;
    property Email: string read FEmail write FEmail;
  end;

  TContact = record
    Phone: string;
    Address: string;
  end;

  TMyEnum = (First, Second, Third);

  TAddress = class
  private
    FCity: string;
    FCountry: string;
  published
    property City: string read FCity write FCity;
    property Country: string read FCountry write FCountry;
  end;

  TNote = class
  private
    FDate: TDateTime;
    FText: string;
  published
    property Date: TDateTime read FDate write FDate;
    property Text: string read FText write FText;
  end;

  TPerson = class
  private
    FName: string;
    FSurname: string;
    FAddresses: TArray<TAddress>;
    FNote: TNote;
    FEnum: TMyEnum;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddAddress(const ACity, ACountry: string);
  published
    [NeonIgnore]
    property Name: string read FName write FName;

    [NeonProperty('LastName')]
    property Surname: string read FSurname write FSurname;

    property Addresses: TArray<TAddress> read FAddresses write FAddresses;
    property Note: TNote read FNote write FNote;
    property Enum: TMyEnum read FEnum write FEnum;
  end;

{ TPerson }

constructor TPerson.Create;
begin
  FNote := TNote.Create;
end;

destructor TPerson.Destroy;
var
  LAddr: TAddress;
begin
  FNote.Free;
  for LAddr in FAddresses do
    LAddr.Free;
  inherited;
end;

procedure TPerson.AddAddress(const ACity, ACountry: string);
var
  LAddr: TAddress;
begin
  LAddr := TAddress.Create;
  LAddr.City := ACity;
  LAddr.Country := ACountry;
  FAddresses := FAddresses + [LAddr];
end;

function DataSet1: TDataSet;
var
  LCDS: TClientDataSet;
begin
  LCDS := TClientDataSet.Create(nil);
  LCDS.Name := 'CDS';
  LCDS.FieldDefs.Add('Name', ftString, 100);
  LCDS.FieldDefs.Add('Surname', ftString, 100);
  LCDS.CreateDataSet;
  LCDS.Open;

  Result := LCDS;
  Result.AppendRecord(['Luca', 'Minuti']);
  Result.AppendRecord(['Alberto', 'Dal Dosso']);
  Result.AppendRecord(['Paolo', 'Rossi']);
end;

function DataSet2: TFDMemTable;
begin
  Result := TFDMemTable.Create(nil);
  Result.Name := 'FDMT';
  Result.FieldDefs.Add('Firstname', ftString, 100);
  Result.FieldDefs.Add('Surname', ftString, 100);
  Result.CreateDataSet;
  Result.AppendRecord(['Alberto', 'Dal Dosso']);
  Result.AppendRecord(['Paolo', 'Rossi']);
  Result.AppendRecord(['Luca', 'Minuti']);
end;

function DataSets: TArray<TDataSet>;
begin
  Result := [DataSet1, DataSet2];
end;

begin
  // Register Horse.Neon middleware
  THorse.Use(Horse.Neon.Neon());

  // GET endpoint: Return TDataSet (TClientDataSet) as JSON
  THorse.Get('/dataset',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LDataSet: TDataSet;
    begin
      LDataSet := DataSet1;
      Res.Send<TDataSet>(LDataSet);
    end);

  // GET endpoint: Return TArray<TDataSet> as JSON using SendArray helper
  THorse.Get('/datasets',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LDataSets: TArray<TDataSet>;
      I: Integer;
    begin
      LDataSets := DataSets;
      try
        Res.SendArray<TDataSet>(LDataSets);
      finally
        for I := 0 to High(LDataSets) do
          LDataSets[I].Free;
      end;
    end);

  // GET endpoint: Return TFDMemTable as JSON
  THorse.Get('/fddataset',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LDataSet: TFDMemTable;
    begin
      LDataSet := DataSet2;
      Res.Send<TFDMemTable>(LDataSet);
    end);

  // POST endpoint: Deserialize JSON body directly to TUser class via Neon
  THorse.Post('/users',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LUser: TUser;
    begin
      LUser := Req.BodyAs<TUser>;
      try
        Writeln('Received User: ' + LUser.Name + ' (' + LUser.Email + ')');
        LUser.Id := 100;
        Res.Send<TUser>(LUser).Status(THTTPStatus.Created);
        LUser := nil;
      finally
        FreeAndNil(LUser);
      end;
    end);

  // GET endpoint: Return object as JSON via Neon RTTI
  THorse.Get('/users/:id',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LUser: TUser;
    begin
      LUser := TUser.Create;
      LUser.Id := Req.Params.Field('id').AsInteger;
      LUser.Name := 'John Doe';
      LUser.Email := 'john.doe@example.com';
      Res.Send<TUser>(LUser);
    end);

  // POST endpoint: Deserialize and send TContact record using THorseNeonRequestHelper & THorseNeonResponseHelper
  THorse.Post('/contacts',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LContact: TContact;
    begin
      LContact := Req.BodyAsRecord<TContact>; // Deserializes JSON -> TContact record
      Writeln('Received Contact: ' + LContact.Phone + ', ' + LContact.Address);
      LContact.Phone := '+1-555-0199';
      Res.SendRecord<TContact>(LContact).Status(THTTPStatus.Created); // Sends record as JSON
    end);

  // GET endpoint: Return complex nested object (TPerson) as JSON
  THorse.Get('/people',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LPerson: TPerson;
    begin
      LPerson := TPerson.Create;
      LPerson.Name := 'Paolo'; // Will be ignored because of [NeonIgnore]
      LPerson.Surname := 'Rossi'; // Will map to "LastName" because of [NeonProperty]
      LPerson.Enum := TMyEnum.Second;
      LPerson.AddAddress('Piacenza', 'Italy');
      LPerson.AddAddress('Parma', 'Italy');
      LPerson.Note.Date := 46268.0; // Fixed date for test repeatability
      LPerson.Note.Text := 'Advanced Serialization Note';
      Res.Send<TPerson>(LPerson); // Horse owns LPerson and will serialize and free it!
    end);

  // POST endpoint: Deserialize and inspect complex object
  THorse.Post('/people',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TNextProc)
    var
      LPerson: TPerson;
    begin
      LPerson := Req.BodyAs<TPerson>;
      try
        Writeln('Received Person: ' + LPerson.Surname + ' (Addresses count: ' + IntToStr(Length(LPerson.Addresses)) + ')');
        Res.Send<TPerson>(LPerson);
        LPerson := nil; // Transfer ownership
      finally
        FreeAndNil(LPerson);
      end;
    end);

  Writeln('Server running on port 9000...');
  THorse.Listen(9000);
end.
