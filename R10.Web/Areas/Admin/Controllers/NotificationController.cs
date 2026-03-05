using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Helpers;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;
using R10.Web.Services;
using R10.Web.Areas.Admin.Views;
using R10.Web.Models.PageViewModels;

namespace R10.Web.Areas.Admin.Controllers
{
    [Authorize]
    [Area("Admin")]
    public class NotificationController : BaseController
    {
        private readonly IApplicationDbContext _repository;
        private readonly INotificationHub _notificationHub;
        private readonly IStringLocalizer<SharedResource> _localizer;

        public NotificationController(IApplicationDbContext repository,
                                      INotificationHub notificationHub, IStringLocalizer<SharedResource> localizer)
        {
            _repository = repository;
            _notificationHub = notificationHub;
            _localizer = localizer;
        }
        private string SidebarTitle => _localizer[AdminNavPages.SidebarTitle].ToString();
        private string SidebarPartialView => "_SidebarNav";

        public async Task<IActionResult> Index()
        {
            var notifications = await _repository.Notifications.Where(n => !n.Viewed && n.UserName == User.Identity.Name && DateTime.Now >= n.EffectiveFrom && (n.EffectiveTo == null || DateTime.Now <= n.EffectiveTo)).ToListAsync();
            //todo: move to ManageController (My Account) ??
            return View("Notification", notifications);
        }

        [HttpPost]
        public async Task<IActionResult> Dismiss(int messageId)
        {
            var notification = await _repository.Notifications.Where(n => n.MessageId == messageId && n.UserName == User.Identity.Name).FirstOrDefaultAsync();
            if (notification != null)
            {
                notification.Viewed = true;
                await _repository.SaveChangesAsync();
                return Ok();
            }
            return BadRequest();
        }

        [AllowAnonymous]
        public async Task<IActionResult> GetCount()
        {
            if (User.Identity.IsAuthenticated)
            {
                var count = await _repository.Notifications.Where(n => !n.Viewed && n.UserName == User.Identity.Name && DateTime.Now >= n.EffectiveFrom && (n.EffectiveTo == null || DateTime.Now <= n.EffectiveTo)).CountAsync();
                return Json(new { count });
            }
            return Json(new { count = 0 });
        }


        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        public async Task<IActionResult> List()
        {
            var sidebarModel = new SidebarPageViewModel()
            {
                Title = SidebarTitle,
                PageTitle = _localizer["Alerts"].ToString(),
                PageId = "notificationListPage",
                MainPartialView = "List",
                //MainViewModel = null,
                SideBarPartialView = SidebarPartialView,
                SideBarViewModel = AdminNavPages.Notifications
            };
            return View("Index", sidebarModel);
        }

        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        public async Task<IActionResult> GetUsers()
        {
            //var result= await _repository.CPiUser.Select(u => new { Email = u.Email }).OrderBy(u=>u.Email).ToListAsync();
            var result= await _repository.CPiUser.OrderBy(u=>u.Email).ToListAsync();
            return Json(result);
        }

        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        [HttpPost]
        public async Task<JsonResult> PageRead([DataSourceRequest] DataSourceRequest request, bool showViewed)
        {
            var notifications = _repository.Notifications.AsQueryable();
            if (!showViewed)
                notifications = notifications.Where(n => !n.Viewed);
            return Json(await notifications.ToDataSourceResultAsync(request));
        }

        public IActionResult GetMessageEntryScreen()
        {
            return PartialView("_MessageEntry");
        }

        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        [HttpPost]
        public async Task<IActionResult> MessageSave([FromBody] Core.Entities.Notification message)
        {
            var recipients = message.UserName.Split(",");
            var added = new List<Core.Entities.Notification>();
            foreach (var item in recipients) {
                var rec = new Core.Entities.Notification
                {
                    Type = message.Type,
                    Title = message.Title,
                    Message = message.Message,
                    UserName = item,
                    EffectiveFrom = message.EffectiveFrom,
                    EffectiveTo = message.EffectiveTo,
                    NavigateToUrl = message.NavigateToUrl
                };
                base.UpdateEntityStamps(rec,rec.MessageId);
                added.Add(rec);
            }
            if (added.Any()) {
                _repository.Notifications.AddRange(added);
                await _repository.SaveChangesAsync();

                foreach (var rec in added)
                {
                    await _notificationHub.RefreshCount(rec.UserName);
                }
            }
            return Ok();
        }

        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        public async Task<IActionResult> Update(
           [Bind(Prefix = "updated")]IList<Core.Entities.Notification> updated,
           [Bind(Prefix = "new")]IList<Core.Entities.Notification> added,
           [Bind(Prefix = "deleted")]IList<Core.Entities.Notification> deleted)
        {
            if (updated.Any() || added.Any())
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                if (added.Any())
                {
                    _repository.Notifications.AddRange(added);
                }

                if (updated.Any())
                {
                    _repository.Notifications.UpdateRange(updated);
                }
                await _repository.SaveChangesAsync();

                foreach (var rec in updated) {
                    await _notificationHub.RefreshCount(rec.UserName);
                }

                foreach (var rec in added)
                {
                    await _notificationHub.RefreshCount(rec.UserName);
                }

                var success = updated.Count() + added.Count() == 1 ?
                _localizer["Alert has been saved successfully."].ToString() :
                _localizer["Alerts have been saved successfully"].ToString();
                return Ok(new { success = success });

            }
            return Ok();
        }

        [Authorize(Policy = CPiAuthorizationPolicy.Administrator)]
        public async Task<IActionResult> Delete([Bind(Prefix = "deleted")] Core.Entities.Notification deleted)
        {
            if (deleted.MessageId > 0)
            {
                //requery, if viewed, then timestamp is new
                var existing = await _repository.Notifications.FirstOrDefaultAsync(n=> n.MessageId==deleted.MessageId);
                _repository.Notifications.Remove(existing);
                await _repository.SaveChangesAsync();

                if (!existing.Viewed)
                {
                    await _notificationHub.RefreshCount(deleted.UserName);
                }

                return Ok(new { success = _localizer["Alert has been deleted successfully."].ToString() });
            }
            return Ok();
        }

       
    }
}