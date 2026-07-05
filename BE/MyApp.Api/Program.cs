using System.Globalization;
using System.Text;
using Hangfire;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using MyApp.Api;
using MyApp.Application.Common.Response;
using MyApp.Application.Common.Services.AuctionRoundPriceHub;
using MyApp.Application.Common.Services.NotificationHub;
using MyApp.Application.CQRS.PaymentDeposit.RealTimeStatusDeposit;
using MyApp.Application.Exceptions;
using MyApp.Core.Entities;
using MyApp.Infrastructure.Data;
using MyApp.Infrastructure.Services.Realtime;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.

builder.Services.AddControllers();

// Learn more about configuring Swagger/OpenAPI at https://aka.ms/aspnetcore/swashbuckle
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

//builder.Services.Configure<ConnectionStringOptions>(builder.Configuration.GetSection(ConnectionStringOptions.SectionName));

builder.Services.AddAppDI(builder.Configuration);

builder.Services.Configure<IdentityOptions>(options =>
{
    options.Password.RequireDigit = false;
    options.Password.RequireLowercase = false;
    options.Password.RequireNonAlphanumeric = false;
    options.Password.RequireUppercase = false;
    options.Password.RequiredLength = 6;
    options.Password.RequiredUniqueChars = 1;
});
builder.Services.AddSwaggerGen(option =>
{
    option.SwaggerDoc("v1", new OpenApiInfo { Title = "Auth Demo", Version = "v1" });
    option.AddSecurityDefinition(
        JwtBearerDefaults.AuthenticationScheme,
        new OpenApiSecurityScheme
        {
            Name = "Authorization",
            In = ParameterLocation.Header,
            Type = SecuritySchemeType.ApiKey,
            Scheme = JwtBearerDefaults.AuthenticationScheme,
        }
    );
    option.AddSecurityRequirement(
        new OpenApiSecurityRequirement()
        {
            {
                new OpenApiSecurityScheme
                {
                    Reference = new OpenApiReference
                    {
                        Type = ReferenceType.SecurityScheme,
                        Id = JwtBearerDefaults.AuthenticationScheme,
                    },
                    Scheme = "Oauth2",
                    Name = JwtBearerDefaults.AuthenticationScheme,
                    In = ParameterLocation.Header,
                },
                new List<string>()
            },
        }
    );
});

builder
    .Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(option =>
    {
        option.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"],
            ValidAudience = builder.Configuration["Jwt:Audience"],
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(builder.Configuration["Jwt:Key"])
            ),
        };
        option.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var tokenFromCookie = context.Request.Cookies["access_token"];
                if (!string.IsNullOrEmpty(tokenFromCookie))
                {
                    context.Token = tokenFromCookie;
                }
                return Task.CompletedTask;
            },
        };
    });
builder.Services.AddAutoMapper(AppDomain.CurrentDomain.GetAssemblies());
builder.Services.AddHttpContextAccessor();
builder.Services.AddCors(options =>
{
    options.AddPolicy(
        "AllowFrontend",
        policy =>
        {
            policy
                .WithOrigins(
                    "http://localhost:5173",
                    "https://digitalauction-fe.pages.dev",
                    "http://localhost:3000",
                    "http://localhost:80",
                    "http://localhost",
                    "http://auctiondigital.mooo.com",
                    "http://161.248.147.123:4000"
                )
                .AllowCredentials()
                .AllowAnyHeader()
                .AllowAnyMethod();
        }
    );
});
var cultureInfo = new CultureInfo("vi-VN");
CultureInfo.DefaultThreadCurrentCulture = cultureInfo;
CultureInfo.DefaultThreadCurrentUICulture = cultureInfo;

builder.Services.AddHangfire(config =>
{
    config.UseSqlServerStorage(builder.Configuration.GetConnectionString("DefaultConnection"));
});

builder.Services.AddHangfireServer();

builder.Services.Configure<ApiBehaviorOptions>(options =>
{
    options.InvalidModelStateResponseFactory = context =>
    {
        var errors = context
            .ModelState.Where(x => x.Value?.Errors.Count > 0)
            .SelectMany(x => x.Value!.Errors)
            .Select(x => x.ErrorMessage)
            .Distinct()
            .ToList();

        var response = new ApiResponse<string>
        {
            Code = StatusCodes.Status400BadRequest,
            Message = string.Join(" | ", errors),
            Data = null,
        };

        return new BadRequestObjectResult(response);
    };
});

builder.Services.AddSignalR();

var app = builder.Build();

// Tự động chạy EF Core migration và seed data khi khởi động
MigrateAndSeed(app);

app.UseMiddleware<ErrorHandlingMiddleware>();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
    app.UseHangfireDashboard();
}
app.UseCors("AllowFrontend");
app.UseHttpsRedirection();

app.UseAuthentication();
app.UseAuthorization();
app.UseStaticFiles(
    new StaticFileOptions
    {
        FileProvider = new PhysicalFileProvider(
            Path.Combine(Directory.GetCurrentDirectory(), "Images")
        ),
        RequestPath = "/Images",
    }
);
app.MapControllers();
app.MapHub<AuctionDepositHub>("/hubs/auctionDeposit");
app.MapHub<NotificationHub>("/hub/notification");
app.MapHub<NotificationsHub>("/hub/notifications");
app.MapHub<AuctionRoundPriceHub>("/hub/auction-round");
app.Run();

static void MigrateAndSeed(WebApplication app)
{
    const int maxRetries = 6;
    for (int attempt = 1; attempt <= maxRetries; attempt++)
    {
        try
        {
            using var scope = app.Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            db.Database.Migrate();
            SeedRoles(db);
            SeedCategories(db);
            SeedAdminAccount(db);
            return;
        }
        catch (Exception ex) when (attempt < maxRetries)
        {
            var logger = app.Services.GetRequiredService<ILogger<Program>>();
            logger.LogWarning("DB migration attempt {Attempt}/{Max} failed: {Msg}. Retrying in 10s…", attempt, maxRetries, ex.Message);
            Thread.Sleep(10_000);
        }
    }
}

static void SeedRoles(AppDbContext db)
{
    if (db.Roles.Any()) return;
    db.Roles.AddRange(
        new Role { RoleId = 1, RoleName = "Admin" },
        new Role { RoleId = 2, RoleName = "Director" },
        new Role { RoleId = 3, RoleName = "Manager" },
        new Role { RoleId = 4, RoleName = "Auctioneer" },
        new Role { RoleId = 5, RoleName = "Customer" }
    );
    SaveWithIdentityInsert(db, "Roles");
}

static void SeedCategories(AppDbContext db)
{
    if (db.AuctionCategories.Any()) return;
    db.AuctionCategories.AddRange(
        new AuctionCategory { CategoryId = 1, CategoryName = "Bất động sản" },
        new AuctionCategory { CategoryId = 2, CategoryName = "Ô tô - Xe máy" },
        new AuctionCategory { CategoryId = 3, CategoryName = "Đồ vật - Cổ vật" },
        new AuctionCategory { CategoryId = 4, CategoryName = "Trang sức - Đồ quý giá" },
        new AuctionCategory { CategoryId = 5, CategoryName = "Khác" }
    );
    SaveWithIdentityInsert(db, "AuctionCategories");
}

// These tables use IDENTITY columns but are seeded with fixed ids (referenced
// elsewhere, e.g. RoleId = 1 for the admin account), so IDENTITY_INSERT must be
// toggled on. It is a connection-scoped setting, hence the explicit transaction
// to keep the SET statements and SaveChanges on the same open connection.
static void SaveWithIdentityInsert(AppDbContext db, string table)
{
    using var tx = db.Database.BeginTransaction();
    db.Database.ExecuteSqlRaw($"SET IDENTITY_INSERT [{table}] ON");
    db.SaveChanges();
    db.Database.ExecuteSqlRaw($"SET IDENTITY_INSERT [{table}] OFF");
    tx.Commit();
}

static void SeedAdminAccount(AppDbContext db)
{
    const string adminEmail = "admin@auction.local";
    if (db.Accounts.Any(a => a.Email == adminEmail)) return;

    var adminId = new Guid("00000000-0000-0000-0000-000000000001");

    var adminUser = new User
    {
        Id = adminId,
        CitizenIdentification = "000000000001",
        Name = "Admin",
        BirthDay = new DateTime(1990, 1, 1),
        Nationality = "Việt Nam",
        Gender = true,
        ValidDate = new DateTime(2030, 1, 1),
        OriginLocation = "Hà Nội",
        RecentLocation = "Hà Nội",
        IssueDate = new DateTime(2020, 1, 1),
        IssueBy = "Cục Cảnh sát QLHC về TTXH",
        CreatedBy = adminId,
        UpdatedBy = adminId,
    };

    if (!db.Users.Any(u => u.Id == adminId))
        db.Users.Add(adminUser);

    db.Accounts.Add(new Account
    {
        AccountId = new Guid("00000000-0000-0000-0000-000000000002"),
        Email = adminEmail,
        PhoneNumber = "0900000001",
        Password = BCrypt.Net.BCrypt.HashPassword("Admin@123"),
        IsActive = true,
        RoleId = 1,
        UserId = adminId,
        CreatedBy = adminId,
        UpdatedBy = adminId,
    });
    db.SaveChanges();
}
