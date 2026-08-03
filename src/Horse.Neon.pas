unit Horse.Neon;

{ ===========================================================================
  Horse.Neon — Middleware de serialização JSON baseado em Neon (RTTI) para Horse.

  Drop-in replacement para Horse.Jhonson. Troque no uses e na chamada:
    - Horse.Jhonson → Horse.Neon
    - Jhonson()     → Neon()  (ou Neon(AConfig) para configuração customizada)

  Request:
    POST/PUT/PATCH com Content-Type application/json → parseia o body em
    TJSONValue e guarda via Req.Body(LJSON). Acessível como Req.Body<TJSONValue>.

  Response:
    - Se Res.Content herda de TJSONValue → serializa com .ToJSON (sem RTTI)
    - Se Res.Content é qualquer outro TObject → serializa via TNeon.ObjectToJSONString

  Class helper BodyAs<T>:
    Deserializa o body JSON diretamente para uma instância de T usando Neon.

  Configuração Neon (INeonConfiguration):
    Por padrão usa TNeonConfiguration.Default. Passe sua própria config via Neon(AConfig).

  NOTA: Delphi-only (XE7+ / Delphi 10+ / Delphi 11 / Delphi 12). Neon não suporta FPC/Lazarus.
  =========================================================================== }

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.Rtti,
  Neon.Core.Persistence,
  Neon.Core.Persistence.JSON,
  Horse,
  Horse.Commons;

type
  /// <summary>
  ///   Class helper que adiciona BodyAs&lt;T&gt; ao THorseRequest para
  ///   deserialização tipada via Neon (para classes e records).
  /// </summary>
  THorseNeonRequestHelper = class helper for THorseRequest
  public
    /// <summary>
    ///   Deserializa o body JSON da requisição para uma instância de T (class)
    ///   usando a configuração padrão do Neon.
    ///   O chamador é responsável por liberar a instância retornada.
    /// </summary>
    function BodyAs<T: class, constructor>: T; overload;

    /// <summary>
    ///   Deserializa o body JSON da requisição para uma instância de T (class)
    ///   usando uma configuração customizada do Neon.
    ///   O chamador é responsável por liberar a instância retornada.
    /// </summary>
    function BodyAs<T: class, constructor>(AConfig: INeonConfiguration): T; overload;

    /// <summary>
    ///   Deserializa o body JSON da requisição para um record T
    ///   usando a configuração padrão do Neon.
    /// </summary>
    function BodyAsRecord<T: record>: T; overload;

    /// <summary>
    ///   Deserializa o body JSON da requisição para um record T
    ///   usando uma configuração customizada do Neon.
    /// </summary>
    function BodyAsRecord<T: record>(AConfig: INeonConfiguration): T; overload;
  end;

  /// <summary>
  ///   Class helper que adiciona SendRecord&lt;T&gt; para records no THorseResponse
  ///   usando Neon.
  /// </summary>
  THorseNeonResponseHelper = class helper for THorseResponse
  public
    /// <summary>
    ///   Serializa e envia um record T como resposta JSON usando a configuração
    ///   padrão do Neon.
    /// </summary>
    function SendRecord<T: record>(const AContent: T): THorseResponse; overload;

    /// <summary>
    ///   Serializa e envia um record T como resposta JSON usando uma configuração
    ///   customizada do Neon.
    /// </summary>
    function SendRecord<T: record>(const AContent: T; AConfig: INeonConfiguration): THorseResponse; overload;

    /// <summary>
    ///   Serializa e envia uma TArray&lt;T&gt; como resposta JSON (TJSONArray) usando Neon.
    /// </summary>
    function SendArray<T>(const AContent: TArray<T>): THorseResponse; overload;

    /// <summary>
    ///   Serializa e envia uma TArray&lt;T&gt; como resposta JSON (TJSONArray) usando uma configuração customizada do Neon.
    /// </summary>
    function SendArray<T>(const AContent: TArray<T>; AConfig: INeonConfiguration): THorseResponse; overload;
  end;

/// <summary>
///   Retorna a configuração padrão do Neon com os serializadores customizados (ex: TDataSetSerializer) registrados.
/// </summary>
function GetDefaultConfig: INeonConfiguration;

/// <summary>
///   Cria o middleware Neon com configuração padrão e charset UTF-8.
/// </summary>
function Neon: THorseCallback; overload;

/// <summary>
///   Cria o middleware Neon com charset customizado.
/// </summary>
function Neon(const ACharset: string): THorseCallback; overload;

/// <summary>
///   Cria o middleware Neon com configuração Neon customizada e charset UTF-8.
/// </summary>
function Neon(AConfig: INeonConfiguration): THorseCallback; overload;

/// <summary>
///   Cria o middleware Neon com charset e configuração Neon customizados.
/// </summary>
function Neon(const ACharset: string; AConfig: INeonConfiguration): THorseCallback; overload;

implementation

uses
  Horse.Exception.Interrupted,
  Neon.Core.Serializers.DB;

function GetDefaultConfig: INeonConfiguration;
begin
  Result := TNeonConfiguration.Default;
  Result.GetSerializers.RegisterSerializer(TDataSetSerializer);
end;

function Neon: THorseCallback;
begin
  Result := Horse.Neon.Neon('UTF-8');
end;

function Neon(const ACharset: string): THorseCallback;
begin
  Result := Horse.Neon.Neon(ACharset, nil);
end;

function Neon(AConfig: INeonConfiguration): THorseCallback;
begin
  Result := Horse.Neon.Neon('UTF-8', AConfig);
end;

function Neon(const ACharset: string; AConfig: INeonConfiguration): THorseCallback;
var
  LCharset: string;
  LConfig: INeonConfiguration;
begin
  LCharset := ACharset;
  if Assigned(AConfig) then
  begin
    LConfig := AConfig;
    LConfig.GetSerializers.RegisterSerializer(TDataSetSerializer);
  end
  else
    LConfig := GetDefaultConfig;

  Result := procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      LJSON: TJSONValue;
      LContentType: string;
      LJSONStr: string;
    begin
      if Req.MethodType in [mtPost, mtPut, mtPatch] then
      begin
        LContentType := Req.RawWebRequest.ContentType;
        if LContentType.StartsWith('application/json', True) then
        begin
          try
            LJSON := TJSONObject.ParseJSONValue(Req.Body);
          except
            Res.Send('Invalid JSON').Status(THTTPStatus.BadRequest);
            raise EHorseCallbackInterrupted.Create;
          end;

          if not Assigned(LJSON) then
          begin
            Res.Send('Invalid JSON').Status(THTTPStatus.BadRequest);
            raise EHorseCallbackInterrupted.Create;
          end;

          Req.Body(LJSON);
        end;
      end;

      try
        Next;
      finally
        if Res.Content <> nil then
        begin
          if Res.Content.InheritsFrom(TJSONValue) then
          begin
            Res.RawWebResponse.Content := TJSONValue(Res.Content).ToJSON;
            Res.RawWebResponse.ContentType := 'application/json; charset=' + LCharset;
          end
          else
          begin
            LJSONStr := TNeon.ObjectToJSONString(Res.Content, LConfig);
            Res.RawWebResponse.Content := LJSONStr;
            Res.RawWebResponse.ContentType := 'application/json; charset=' + LCharset;
          end;
        end;
      end;
    end;
end;

{ THorseNeonRequestHelper }

function THorseNeonRequestHelper.BodyAs<T>: T;
begin
  Result := BodyAs<T>(nil);
end;

function THorseNeonRequestHelper.BodyAs<T>(AConfig: INeonConfiguration): T;
var
  LBody: TJSONValue;
  LConfig: INeonConfiguration;
begin
  LBody := Self.Body<TJSONValue>;
  if not Assigned(LBody) then
    raise EHorseCallbackInterrupted.Create('Request body is empty or not parsed as JSON');

  if Assigned(AConfig) then
  begin
    LConfig := AConfig;
    LConfig.GetSerializers.RegisterSerializer(TDataSetSerializer);
  end
  else
    LConfig := GetDefaultConfig;

  Result := TNeon.JSONToObject<T>(LBody, LConfig);
end;

function THorseNeonRequestHelper.BodyAsRecord<T>: T;
begin
  Result := BodyAsRecord<T>(nil);
end;

function THorseNeonRequestHelper.BodyAsRecord<T>(AConfig: INeonConfiguration): T;
var
  LBody: TJSONValue;
  LConfig: INeonConfiguration;
begin
  LBody := Self.Body<TJSONValue>;
  if not Assigned(LBody) then
    raise EHorseCallbackInterrupted.Create('Request body is empty or not parsed as JSON');

  if Assigned(AConfig) then
  begin
    LConfig := AConfig;
    LConfig.GetSerializers.RegisterSerializer(TDataSetSerializer);
  end
  else
    LConfig := GetDefaultConfig;

  Result := TNeon.JSONToValue<T>(LBody, LConfig);
end;

{ THorseNeonResponseHelper }

function THorseNeonResponseHelper.SendRecord<T>(const AContent: T): THorseResponse;
begin
  Result := SendRecord<T>(AContent, nil);
end;

function THorseNeonResponseHelper.SendRecord<T>(const AContent: T; AConfig: INeonConfiguration): THorseResponse;
var
  LJSON: TJSONValue;
  LConfig: INeonConfiguration;
begin
  if Assigned(AConfig) then
  begin
    LConfig := AConfig;
    LConfig.GetSerializers.RegisterSerializer(TDataSetSerializer);
  end
  else
    LConfig := GetDefaultConfig;

  LJSON := TNeon.ValueToJSON(TValue.From<T>(AContent), LConfig);
  Result := Self.Send(LJSON);
end;

function THorseNeonResponseHelper.SendArray<T>(const AContent: TArray<T>): THorseResponse;
begin
  Result := SendArray<T>(AContent, nil);
end;

function THorseNeonResponseHelper.SendArray<T>(const AContent: TArray<T>; AConfig: INeonConfiguration): THorseResponse;
var
  LJSON: TJSONValue;
  LConfig: INeonConfiguration;
begin
  if Assigned(AConfig) then
  begin
    LConfig := AConfig;
    LConfig.GetSerializers.RegisterSerializer(TDataSetSerializer);
  end
  else
    LConfig := GetDefaultConfig;

  LJSON := TNeon.ValueToJSON(TValue.From<TArray<T>>(AContent), LConfig);
  Result := Self.Send(LJSON);
end;

end.
