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
using R10.Core.Entities.Clearance;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Web.Areas.Clearance.ViewModels;
using R10.Web.Areas.DMS.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Models;
using R10.Web.Security;

namespace R10.Web.Areas.Clearance.Controllers
{
    [Area("SearchRequest"), Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
    public class TmcDiscussionController : BaseController
    {
        private readonly IAuthorizationService _authService;
        private readonly ITmcClearanceService _clearanceService;
        private readonly IChildEntityService<TmcClearance, TmcDiscussion> _discussionService;
        private readonly IParentEntityService<TmcDiscussion, TmcDiscussionReply> _dicussionReplyService;
        private readonly IStringLocalizer<SharedResource> _localizer;

        protected string UserId { get => User.GetUserIdentifier(); }

        public TmcDiscussionController(
            IChildEntityService<TmcClearance, TmcDiscussion> discussionService,
            IParentEntityService<TmcDiscussion, TmcDiscussionReply> dicussionReplyService,
            IStringLocalizer<SharedResource> localizer,
            ITmcClearanceService disclosureService,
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
            var result = await _discussionService.QueryableList.Where(a => a.TmcId == id)
                        .Select(rt => new ClearanceDiscussionViewModel
                        {
                            DiscussId = rt.DiscussId,
                            TmcId = rt.TmcId,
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

            bool isUserReviewerInTMC = await _clearanceService.IsUserReviewerInTMC(id);
            //Filter Comments base on IsPrivate
            //If user is not admin and user is not Reviewer in TMC of the record and IsPrivate = true, remove
            if (!User.IsAdmin() && !isUserReviewerInTMC)
            {
                result.RemoveAll(a => a.IsPrivate == true);
            }
            ////If false, only Inventors and Reviewers on the case, DMS modify users, and admin can see
            //if (!isUserClearanceModify && !User.IsAdmin())
            //{
            //    result.RemoveAll(a => a.IsPrivate == false);
            //}

            return Json(result.ToDataSourceResult(request));
        }

        [Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionUpdate([DataSourceRequest] DataSourceRequest request, TmcDiscussion discussion, int TmcId, bool isUpdate)
        {
            if (TmcId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<TmcDiscussion> added = Enumerable.Empty<TmcDiscussion>();
                IEnumerable<TmcDiscussion> updated = Enumerable.Empty<TmcDiscussion>();
                IEnumerable<TmcDiscussion> deleted = Enumerable.Empty<TmcDiscussion>();

                if (isUpdate && discussion.UserId == UserId)
                {
                    updated = new List<TmcDiscussion>() { discussion };
                }
                else
                {
                    added = new List<TmcDiscussion>() { discussion };
                }
                

                await _discussionService.Update(TmcId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ? 
                    _localizer["Discussion has been saved successfully."].ToString() :
                    _localizer["Discussions have been saved successfully"].ToString();
                return Ok(new { success = success, TmcId = TmcId });
            }
            return Ok();
        }

        [Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> DiscussionDelete([DataSourceRequest] DataSourceRequest request, TmcDiscussion deleted)
        {
            if (deleted.DiscussId > 0 && deleted.UserId == UserId)
            {
                await _discussionService.Update(deleted.TmcId, User.GetUserName(), new List<TmcDiscussion>(), new List<TmcDiscussion>(), new List<TmcDiscussion>() { deleted });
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

        [Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyUpdate([DataSourceRequest] DataSourceRequest request, TmcDiscussionReply reply, int discussId, bool isUpdate, int TmcId)
        {
            if (discussId != 0)
            {
                if (!ModelState.IsValid)
                    return new JsonBadRequest(new { errors = ModelState.Errors() });

                IEnumerable<TmcDiscussionReply> added = Enumerable.Empty<TmcDiscussionReply>();
                IEnumerable<TmcDiscussionReply> updated = Enumerable.Empty<TmcDiscussionReply>();
                IEnumerable<TmcDiscussionReply> deleted = Enumerable.Empty<TmcDiscussionReply>();

                if (isUpdate && reply.UserId == UserId)
                {
                    updated = new List<TmcDiscussionReply>() { reply };
                }
                else
                {
                    added = new List<TmcDiscussionReply>() { reply };
                }

                await _dicussionReplyService.ChildService.Update(discussId, User.GetUserName(), updated, added, deleted);
                var success = deleted.Count() + updated.Count() + added.Count() == 1 ?
                _localizer["Reply has been saved successfully."].ToString() :
                _localizer["Replies have been saved successfully"].ToString();
                return Ok(new { success = success, TmcId = TmcId });
            }
            return Ok();
        }

        [Authorize(Policy = SearchRequestAuthorizationPolicy.CanAccessSystem)]
        public async Task<Microsoft.AspNetCore.Mvc.ActionResult> ReplyDelete([DataSourceRequest] DataSourceRequest request, TmcDiscussionReply deleted)
        {
            if (deleted.ReplyId > 0 && deleted.UserId == UserId)
            {
                await _dicussionReplyService.ChildService.Update(deleted.DiscussId, User.GetUserName(), new List<TmcDiscussionReply>(), new List<TmcDiscussionReply>(), new List<TmcDiscussionReply>() { deleted });
                return Ok(new { success = _localizer["Reply has been deleted successfully."].ToString() });
            }
            return Ok();
        }
    }
}