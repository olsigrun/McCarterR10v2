using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using Azure.Extensions.AspNetCore.Configuration.Secrets;
using Azure.Identity;
using Azure.Security.KeyVault.Secrets;
using Microsoft.AspNetCore;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Serilog;

namespace R10.Web
{
    public class Program
    {
        public static void Main(string[] args)
        {

            Log.Logger = new LoggerConfiguration()
                        .ReadFrom.Configuration(Configuration)
                        .CreateLogger();
            //try
            //{
            //    BuildWebHost(args).Run();
            //}
            //catch (Exception ex)
            //{
            //    Log.Fatal(ex, "Host terminated unexpectedly");
            //}
            //finally
            //{
            //    Log.CloseAndFlush();
            //}

            Log.Information("Starting up");

            try
            {
                var builder = WebApplication.CreateBuilder(args);
                var env = builder.Environment;

                builder.Host.UseSerilog((ctx, cfg) => cfg.ReadFrom.Configuration(ctx.Configuration));

                // Manually create an instance of the Startup class
                var startup = new Startup(builder.Configuration, env);

                // Manually call ConfigureServices()
                startup.ConfigureServices(builder.Services);

                var app = builder.Build();

                // Fetch all the dependencies from the DI container 
                // var hostLifetime = app.Services.GetRequiredService<IHostApplicationLifetime>();
                // As pointed out by DavidFowler, IHostApplicationLifetime is exposed directly on ApplicationBuilder

                // Call Configure(), passing in the dependencies
                startup.Configure(app, env);

                app.Run();
            }
            catch (Exception ex)
            {
                Log.Fatal(ex, "Host terminated unexpectedly");
            }
            finally
            {
                Log.Information("Shut down complete");
                Log.CloseAndFlush();
            }
        }

        //public static IWebHost BuildWebHost(string[] args) =>
        //    WebHost.CreateDefaultBuilder(args)
        //       // .UseKestrel(options => options.AddServerHeader = false)
        //        .UseIISIntegration()
        //        .UseSerilog()
        //        .UseStartup<Startup>()
        //        .Build();

        //public static IConfiguration Configuration { get; } = 
        //    new ConfigurationBuilder()
        //           .SetBasePath(Directory.GetCurrentDirectory())
        //           .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
        //           .AddJsonFile($"appsettings.{Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production"}.json", optional: true)
        //           //.AddEnvironmentVariables() //auto added
        //           .Build();

        public static IConfiguration Configuration {
            get {
                var builder = new ConfigurationBuilder()
                 .SetBasePath(Directory.GetCurrentDirectory())
                 .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
                 .AddJsonFile($"appsettings.{Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production"}.json", optional: true);
                //.AddEnvironmentVariables() //auto added

                string? keyVaultEndpoint = Environment.GetEnvironmentVariable("KV_ENDPOINT");
                if (!string.IsNullOrEmpty(keyVaultEndpoint))
                {
                    var secretClient = new SecretClient(new(keyVaultEndpoint), new DefaultAzureCredential());
                    builder.AddAzureKeyVault(secretClient, new KeyVaultSecretManager());
                }
                return builder.Build();
            }
        } 
          





    }
}
