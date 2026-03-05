using Kendo.Mvc.Extensions;
using Microsoft.AspNetCore.SignalR;
using R10.Core.Entities;
using R10.Core.Interfaces;
using System;
using System.Threading.Tasks;
using System.Linq;
using Microsoft.EntityFrameworkCore;

namespace R10.Web.Services
{
   
    public class NotificationHub : Hub, INotificationHub
    {
        private readonly IApplicationDbContext _repository;
        private readonly IHubContext<NotificationHub> _context;
        public NotificationHub(IApplicationDbContext repository, IHubContext<NotificationHub> context) :base()
        {
            _repository = repository;
            _context = context;
        }

        public override async Task OnConnectedAsync()
        {
            var userName = Context.User.Identity.Name;
            var connection = await _repository.NotificationConnections.Where(c => c.UserName == userName).FirstOrDefaultAsync();
            if (connection != null)
            {
                connection.ConnectionId = Context.ConnectionId;
                connection.ConnectedOn = DateTime.Now;
                connection.Active = true;
                _repository.NotificationConnections.Update(connection);
            }
            else {
                _repository.NotificationConnections.Add(new NotificationConnection
                {
                    UserName = userName,
                    ConnectionId = Context.ConnectionId,
                    ConnectedOn = DateTime.Now,
                    Active = true
            });
            }
            await _repository.SaveChangesAsync();
            await base.OnConnectedAsync();
        }

        public override async Task OnDisconnectedAsync(Exception exception)
        {
            var userName = Context.User.Identity.Name;
            var connection = await _repository.NotificationConnections.Where(c => c.UserName == userName).FirstOrDefaultAsync();
            if (connection != null)
            {
                connection.Active = false;
                _repository.NotificationConnections.Update(connection);
            }
            await _repository.SaveChangesAsync();
            await base.OnDisconnectedAsync(exception);
        }

        public async Task RefreshCount(string userName)
        {
            if (string.IsNullOrEmpty(userName))
                await _context.Clients.All.SendAsync("refreshCount");
            else {
                var connection = await _repository.NotificationConnections.Where(c => c.UserName == userName).FirstOrDefaultAsync();
                if (connection != null) {
                    await _context.Clients.Client(connection.ConnectionId).SendAsync("refreshCount");
                }
            }
        }

        public async Task SendMessage(string userName, string message)
        {
            if (string.IsNullOrEmpty(userName))
                await _context.Clients.All.SendAsync("newMessage", message);
            else
            {
                var connection = await _repository.NotificationConnections.Where(c => c.UserName == userName).FirstOrDefaultAsync();
                if (connection != null)
                {
                    await _context.Clients.Client(connection.ConnectionId).SendAsync("newMessage", message);
                }
            }
        }
        
    }

    public interface INotificationHub
    {
        Task RefreshCount(string userName);
        Task SendMessage(string userName, string message);
        Task OnConnectedAsync();
        Task OnDisconnectedAsync(Exception exception);

    }
}
