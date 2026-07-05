FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

# Copy project files for layer-cached restore
COPY MyApp.Api.sln .
COPY MyApp.Api/MyApp.Api.csproj MyApp.Api/
COPY MyApp.Application/MyApp.Application.csproj MyApp.Application/
COPY MyApp.Core/MyApp.Core.csproj MyApp.Core/
COPY MyApp.Infrastructure/MyApp.Infrastructure.csproj MyApp.Infrastructure/

RUN dotnet restore MyApp.Api/MyApp.Api.csproj

# Copy all source code and publish
COPY . .
RUN dotnet publish MyApp.Api/MyApp.Api.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS final
WORKDIR /app
COPY --from=build /app/publish .
RUN mkdir -p /app/Images
EXPOSE 5112
ENTRYPOINT ["dotnet", "MyApp.Api.dll"]
