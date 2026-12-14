# WorkOrder Modernization Lab — web app container
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS base
WORKDIR /app
EXPOSE 8080
ENV ASPNETCORE_URLS=http://+:8080

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY WorkOrders.sln ./
COPY src/WorkOrders.Core/*.csproj src/WorkOrders.Core/
COPY src/WorkOrders.Infrastructure/*.csproj src/WorkOrders.Infrastructure/
COPY src/WorkOrders.FileWorker/*.csproj src/WorkOrders.FileWorker/
COPY src/WorkOrders.Web/*.csproj src/WorkOrders.Web/
RUN dotnet restore WorkOrders.sln
COPY . .
RUN dotnet publish src/WorkOrders.Web/WorkOrders.Web.csproj -c Release -o /app/publish --no-restore

FROM base AS final
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "WorkOrders.Web.dll"]
