using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using iText.IO.Util;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities.PatClearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.PatClearance.ViewModels;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.PatClearance.Controllers
{
    [Area("PatClearance"), Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
    public class PacDiscussionController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IPacClearanceService _clearanceService;
        private readonly IChildEntityService<PacClearance, PacDiscussion> _discussionService;
        private readonly IParentEntityService<PacDiscussion, PacDiscussionReply> _dicussionReplyService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        protected string UserId { get => User.GetUserIdentifier(); }

        public PacDiscussionController(
            IChildEntityService<PacClearance, PacDiscussion> discussionService,
            IParentEntityService<PacDiscussion, PacDiscussionReply> dicussionReplyService,
            IStringLocalizer<SharedResource> localizer,
            IPacClearanceService disclosureService,
            IAuthorizationService authService)
        {
            _discussionService = discussionService;
            _dicussionReplyService = dicussionReplyService;
            _localizer = localizer;
            _authService = authService;
            _clearanceService = disclosureService;
        }

        public async Task<IActionResult> DiscussionsRead([DataSourceRequest] DataSourceRequest request, int id, bool canEditRecord)
        { 
            var result = await _discussionService.QueryableList.Where(a => a.PacId == id)
                        .Select(rt => new ClearanceDiscussionViewModel
                        {
                            DiscussId = rt.DiscussId,
                            PacId = rt.PacId,
                            DiscussionMsg = rt.DiscussionMsg,
                            OrderOfEntry = rt.OrderOfEntry,
                            CreatedBy = rt.CreatedBy,
                            DateCreated = rt.DateCreated,
                            UpdatedBy = rt.UpdatedBy,
                            LastUpdate = rt.LastUpdate,
                            tStamp = rt.tStamp,
                            noOfReplies = rt.Replies.Count,
                            CanDelete = rt.UserId == UserId,
                            CanEdit = rt.UserId == UserId,
                            UserId = rt.UserId,
                            IsPrivate = rt.IsPrivate,
                            CanEditRecord = canEditRecord
                        }).ToListAsync();
            
            //bool isUserClearanceModify = (await _authService.AuthorizeAsync(User, PatentClearanceAuthorizationPolicy.FullModify)).Succeeded;
            ////Filter Comments base on IsPrivate
            ////If user is not admin and IsPrivate = true, remove
            //if (!User.IsAdmin())
            //{
            //    result.RemoveAll(a => a.IsPrivate == true);
            //}     
            ////If false, only Inventors and Reviewers on the case, DMS modify users, and admin can see
            //if (!isUserClearanceModify && !User.IsAdmin())
            //{
            //    result.RemoveAll(a => a.IsPrivate == false);
            //}

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionUpdate([DataSourceRequest] DataSourceRequest request, PacDiscussion discussion, int PacId, bool isUpdate)
        {
            if (PacId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PacDiscussion> added = Enumerable.Empty<PacDiscussion>();
                IEnumerable<PacDiscussion> updated = Enumerable.Empty<PacDiscussion>();
                IEnumerable<PacDiscussion> deleted = Enumerable.Empty<PacDiscussion>();

                if (isUpdate && discussion.UserId == UserId)
                {
                    updated = new List<PacDiscussion>() { discussion };
                }
                else
                {
                    added = new List<PacDiscussion>() { discussion };
                }
                

                await _discussionService.Update(PacId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ? 
                    _localizer["Discussion has been saved successfully."].ToString() :
                    _localizer["Discussions have been saved successfully"].ToString();
                return Ok(new { success = success, PacId = PacId });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionDelete([DataSourceRequest] DataSourceRequest request, PacDiscussion deleted)
        {
            if (deleted.DiscussId > 0 && deleted.UserId == UserId)
            {
                await _discussionService.Update(deleted.PacId, User.GetUserName(), new List<PacDiscussion>(), new List<PacDiscussion>(), new List<PacDiscussion>() { deleted });
                return Ok(new { success = _localizer["Discussion has been deleted successfully."].ToString() });
            }
            return Ok();
        }

        public async Task<IActionResult> RepliesRead([DataSourceRequest] DataSourceRequest request, int discussId)
        {           
            var result = (await _dicussionReplyService.ChildService.QueryableList.Where(a => a.DiscussId == discussId)
                        .Select(rt => new DisclosureDiscussionReplyViewModel
                        {
                            ReplyId = rt.ReplyId,
                            DiscussId = rt.DiscussId,                            
                            ReplyMsg = rt.ReplyMsg,
                            OrderOfEntry = rt.OrderOfEntry,                           
                            CreatedBy = rt.CreatedBy,
                            DateCreated = rt.DateCreated,
                            UpdatedBy = rt.UpdatedBy,
                            LastUpdate = rt.LastUpdate,
                            tStamp = rt.tStamp,                           
                            CanDelete = rt.UserId == UserId,
                            CanEdit = rt.UserId == UserId,
                            UserId = rt.UserId
                        }).ToListAsync()).ToDataSourceResult(request);

            return Json(result);
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyUpdate([DataSourceRequest] DataSourceRequest request, PacDiscussionReply reply, int discussId, bool isUpdate, int PacId)
        {
            if (discussId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<PacDiscussionReply> added = Enumerable.Empty<PacDiscussionReply>();
                IEnumerable<PacDiscussionReply> updated = Enumerable.Empty<PacDiscussionReply>();
                IEnumerable<PacDiscussionReply> deleted = Enumerable.Empty<PacDiscussionReply>();

                if (isUpdate && reply.UserId == UserId)
                {
                    updated = new List<PacDiscussionReply>() { reply };
                }
                else
                {
                    added = new List<PacDiscussionReply>() { reply };
                }

                await _dicussionReplyService.ChildService.Update(discussId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Reply has been saved successfully."].ToString() :
                _localizer["Replies have been saved successfully"].ToString();
                return Ok(new { success = success, PacId = PacId });
            }
            return Ok();
        }

        [Authorize(Policy = PatentClearanceAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyDelete([DataSourceRequest] DataSourceRequest request, PacDiscussionReply deleted)
        {
            if (deleted.ReplyId > 0 && deleted.UserId == UserId)
            {
                await _dicussionReplyService.ChildService.Update(deleted.DiscussId, User.GetUserName(), new List<PacDiscussionReply>(), new List<PacDiscussionReply>(), new List<PacDiscussionReply>() { deleted });
                return Ok(new { success = _localizer["Reply has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}