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
using R10.Core.Entities.DMS;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.DMS;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSDiscussionController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly IDisclosureService _disclosureService;
        private readonly IChildEntityService<Disclosure, DMSDiscussion> _discussionService;
        private readonly IParentEntityService<DMSDiscussion, DMSDiscussionReply> _dicussionReplyService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        protected string UserId { get => User.GetUserIdentifier(); }

        public DMSDiscussionController(
            IChildEntityService<Disclosure, DMSDiscussion> discussionService,
            IParentEntityService<DMSDiscussion, DMSDiscussionReply> dicussionReplyService,
            IStringLocalizer<SharedResource> localizer,
            IDisclosureService disclosureService,
            IAuthorizationService authService)
        {
            _discussionService = discussionService;
            _dicussionReplyService = dicussionReplyService;
            _localizer = localizer;
            _authService = authService;
            _disclosureService = disclosureService;
        }

        public async Task<IActionResult> DiscussionsRead([DataSourceRequest] DataSourceRequest request, int id, bool canEditRecord)
        { 
            var result = await _discussionService.QueryableList.Where(a => a.DMSId == id)
                        .Select(rt => new DisclosureDiscussionViewModel
                        {
                            DiscussId = rt.DiscussId,
                            DMSId = rt.DMSId,
                            DiscussionMsg = rt.DiscussionMsg,
                            OrderOfEntry = rt.OrderOfEntry,
                            Recommendation = rt.Recommendation,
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

            bool isUserReviewerInDMS = await _disclosureService.IsUserReviewerInDMS(id);
            bool isUserInventorInDMS = await _disclosureService.IsUserInventorInDMS(id);
            bool isUserDMSModify = (await _authService.AuthorizeAsync(User, DMSAuthorizationPolicy.FullModify)).Succeeded;
            //Filter Comments base on IsPrivate
            //If user is not reviewer on the case or admin and IsPrivate = true, remove
            if ( !isUserReviewerInDMS && !User.IsAdmin())
            {
                result.RemoveAll(a => a.IsPrivate == true);
            }     
            //If false, only Inventors and Reviewers on the case, DMS modify users, and admin can see
            if (!isUserReviewerInDMS && !isUserInventorInDMS && !isUserDMSModify && !User.IsAdmin())
            {
                result.RemoveAll(a => a.IsPrivate == false);
            }

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionUpdate([DataSourceRequest] DataSourceRequest request, DMSDiscussion discussion, int dmsId, bool isUpdate)
        {
            if (dmsId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<DMSDiscussion> added = Enumerable.Empty<DMSDiscussion>();
                IEnumerable<DMSDiscussion> updated = Enumerable.Empty<DMSDiscussion>();
                IEnumerable<DMSDiscussion> deleted = Enumerable.Empty<DMSDiscussion>();

                if (isUpdate && discussion.UserId == UserId)
                {
                    updated = new List<DMSDiscussion>() { discussion };
                }
                else
                {
                    added = new List<DMSDiscussion>() { discussion };
                }
                

                await _discussionService.Update(dmsId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ? 
                    _localizer["Discussion has been saved successfully."].ToString() :
                    _localizer["Discussions have been saved successfully"].ToString();
                return Ok(new { success = success, dmsId = dmsId });
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionDelete([DataSourceRequest] DataSourceRequest request, DMSDiscussion deleted)
        {
            if (deleted.DiscussId > 0 && deleted.UserId == UserId)
            {
                await _discussionService.Update(deleted.DMSId, User.GetUserName(), new List<DMSDiscussion>(), new List<DMSDiscussion>(), new List<DMSDiscussion>() { deleted });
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

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyUpdate([DataSourceRequest] DataSourceRequest request, DMSDiscussionReply reply, int discussId, bool isUpdate, int dmsId)
        {
            if (discussId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<DMSDiscussionReply> added = Enumerable.Empty<DMSDiscussionReply>();
                IEnumerable<DMSDiscussionReply> updated = Enumerable.Empty<DMSDiscussionReply>();
                IEnumerable<DMSDiscussionReply> deleted = Enumerable.Empty<DMSDiscussionReply>();

                if (isUpdate && reply.UserId == UserId)
                {
                    updated = new List<DMSDiscussionReply>() { reply };
                }
                else
                {
                    added = new List<DMSDiscussionReply>() { reply };
                }

                await _dicussionReplyService.ChildService.Update(discussId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Reply has been saved successfully."].ToString() :
                _localizer["Replies have been saved successfully"].ToString();
                return Ok(new { success = success, dmsId = dmsId });
            }
            return Ok();
        }

        [Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyDelete([DataSourceRequest] DataSourceRequest request, DMSDiscussionReply deleted)
        {
            if (deleted.ReplyId > 0 && deleted.UserId == UserId)
            {
                await _dicussionReplyService.ChildService.Update(deleted.DiscussId, User.GetUserName(), new List<DMSDiscussionReply>(), new List<DMSDiscussionReply>(), new List<DMSDiscussionReply>() { deleted });
                return Ok(new { success = _localizer["Reply has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}