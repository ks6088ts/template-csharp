# The image tag selects the SDK, so global.json is not copied. Both are updated separately.
# The output is portable IL: build once on the native platform, without emulation.
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0.405-noble@sha256:20ea3ff66cb468380b277c332b64cf816a385e44179a11f43fbd9385de4b0f60 AS build

WORKDIR /source

COPY Directory.Build.props Directory.Packages.props ./
COPY src ./src

RUN --mount=type=cache,target=/root/.nuget/packages \
    dotnet restore src/TemplateCsharp.Cli --locked-mode

ARG VERSION=0.0.0-dev
ARG REVISION=
RUN --mount=type=cache,target=/root/.nuget/packages \
    dotnet publish src/TemplateCsharp.Cli --no-restore --configuration Release --output /out \
      -p:UseAppHost=false -p:ContinuousIntegrationBuild=true \
      -p:Version="$VERSION" -p:SourceRevisionId="$REVISION"

# Chiseled: no shell or package manager.
FROM mcr.microsoft.com/dotnet/runtime:10.0.16-noble-chiseled@sha256:4b36d20ce5c8478d4510d9c122decdbc449b9265784cf0c5d2f7955aefead3d0 AS runtime

# Diagnostics write to /tmp, which is not available on a read-only file system.
ENV DOTNET_EnableDiagnostics=0

WORKDIR /app
COPY --from=build /out .

# The `app` user of the base image. Numeric, so runtimes can verify that it is not root.
USER 1654

ENTRYPOINT ["dotnet", "template-csharp.dll"]
CMD ["--help"]
