# Horse.Neon 🦄⚡

Neon (RTTI-based JSON serialization engine) middleware for [Horse](https://github.com/HashLoad/horse).

**Horse.Neon** allows you to seamlessly serialize and deserialize Delphi objects (`TObject` descendants, classes, records, generic lists, etc.) to and from JSON using the powerful [Neon](https://github.com/paolo-rossi/delphi-neon) serialization library.

It serves as a drop-in, feature-rich replacement for `Horse.Jhonson`.

---

## ⚙️ Prerequisites & Neon Installation

Before using `Horse.Neon`, you must have **Neon** ([delphi-neon](https://github.com/paolo-rossi/delphi-neon)) installed in your Delphi environment.

### Option 1: Using Boss Package Manager (Recommended)

If you use [Boss](https://github.com/HashLoad/boss), install `delphi-neon` and `horse-neon` in your project:

```bash
boss install github.com/paolo-rossi/delphi-neon
boss install github.com/usofm/horse-neon
```

### Option 2: Manual Installation (Library Search Path)

1. Clone or download [delphi-neon](https://github.com/paolo-rossi/delphi-neon):
   ```bash
   git clone https://github.com/paolo-rossi/delphi-neon.git
   ```
2. Clone or download [horse-neon](https://github.com/usofm/horse-neon):
   ```bash
   git clone https://github.com/usofm/horse-neon.git
   ```
3. Add the `Source` directory of Neon and `src` directory of `horse-neon` to your Delphi project's **Search Path** (`Project -> Options -> Building -> Delphi Compiler -> Search Path`):
   - `C:\path\to\delphi-neon\Source`
   - `C:\path\to\horse-neon\src`

> ⚠️ **Note**: Neon relies on Delphi RTTI (`System.Rtti`) and is supported on **Delphi XE7 and higher** (including Delphi 10.x, 11 Alexandria, and 12 Athens). Neon does **not** support FPC/Lazarus.

---

## ⚡ Quick Start

### Migration from `Horse.Jhonson`

Migrating from `Horse.Jhonson` to `Horse.Neon` is as simple as updating your `uses` and middleware initialization:

```diff
 uses
-  Horse, Horse.Jhonson;
+  Horse, Horse.Neon;

 begin
-  THorse.Use(Jhonson);
+  THorse.Use(Neon);
```

### Complete Usage Example

```pascal
program MyHorseApp;

{$APPTYPE CONSOLE}

uses
  Horse,
  Horse.Neon,
  Neon.Core.Persistence,
  Neon.Core.Types,
  System.SysUtils;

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

begin
  // Register Horse.Neon middleware with default configuration
  THorse.Use(Neon);

  // POST: Receive JSON body and deserialize directly to TUser class
  THorse.Post('/users',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      LUser: TUser;
    begin
      LUser := Req.BodyAs<TUser>; // Neon deserializes JSON -> TUser
      try
        LUser.Id := 42;
        Res.Send<TUser>(LUser).Status(THTTPStatus.Created);
      finally
        LUser.Free;
      end;
    end);

  // GET: Return TUser instance automatically serialized to JSON
  THorse.Get('/users/:id',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      LUser: TUser;
    begin
      LUser := TUser.Create;
      LUser.Id := Req.Params.Field('id').AsInteger;
      LUser.Name := 'Hamyar';
      LUser.Email := 'hamyar@example.com';
      Res.Send<TUser>(LUser); // Auto-serialized by Neon RTTI
    end);

  THorse.Listen(9000);
end.
```

---

## 💡 Key Features & Architectural Highlights

### 1. Dual Serialization Paths
Inspired by [WiRL REST Library](https://github.com/delphi-blocks/WiRL) (`TWiRLObjectProvider`):
- **`TJSONValue` & descendants**: Serialized directly via `.ToJSON` (zero RTTI overhead for raw JSON objects).
- **Any Delphi `TObject`**: Serialized via `TNeon.ObjectToJSONString(Res.Content, Config)` using full RTTI mapping.

### 2. Typed Deserialization with `BodyAs<T>`
`Horse.Neon` provides a `THorseRequest` class helper `BodyAs<T>`:
```pascal
var
  LUser: TUser;
begin
  LUser := Req.BodyAs<TUser>; // Deserializes request JSON body directly to TUser
```

### 3. Flexible Neon Configuration (`INeonConfiguration`)
You can pass custom Neon configuration rules to the middleware:

```pascal
uses Horse, Horse.Neon, Neon.Core.Persistence, Neon.Core.Types;

begin
  // Example: Use camelCase formatting, ignore 'F' field prefixes, and publish public members
  THorse.Use(Neon(
    TNeonConfiguration.Default
      .SetMemberCase(TNeonCase.CamelCase)       // {"userName": "John"}
      .SetVisibility([mvPublic, mvPublished])    // Serialize public & published
      .SetIgnoreFieldPrefix(True)                // Strip 'F' prefix
      .SetUseUTCDate(True)                      // Output ISO 8601 UTC dates
  ));
```

### 4. Custom Charset & Instance Isolation
`Horse.Neon` supports custom charsets and captures configurations inside closures, making it completely thread-safe and compatible with Horse's `THorseInstance` multi-instance architecture:

```pascal
THorse.Use(Neon('ISO-8859-1', LCustomConfig));
```

---

## 📄 License

`Horse.Neon` is licensed under the [MIT License](LICENSE).
