using AutoMapper;
using AutoMapper.QueryableExtensions;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using R10.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Localization;
using R10.Core.Entities;
using R10.Core.Entities.Documents;
using R10.Core.Entities.Patent;
using R10.Core.Exceptions;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using R10.Web.Services.DocumentStorage;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.Patent.Controllers
{
    [Area("Patent"), Authorize(Policy = PatentAuthorizationPolicy.CanAccessSystem)]
    public class CostTrackingImageController : BaseController, IImageController
    {
        private readonly IPatImageCostViewModelService _imageViewModelService;
        protected readonly ICostTrackingService<PatCostTrack> _costTrackingService;
        private readonly IDocumentsViewModelService _docViewModelService;

        public CostTrackingImageController(
                IPatImageCostViewModelService imageViewModelService,
                IDocumentsViewModelService docViewModelService,
                IDocumentService docService) 
        {
            _imageViewModelService = imageViewModelService;
            _docViewModelService = docViewModelService;
        }

        public async Task<IActionResult> ImageRead([DataSourceRequest] DataSourceRequest request, int parentId, List<QueryFilterViewModel> criteria)
        {
            if (ModelState.IsValid)
            {
                var images = await _imageViewModelService.CreateViewModelForList(parentId);
                if (criteria.Count > 0)
                {
                    images = await _docViewModelService.ApplyCriteria(images, criteria);
                    var filteredImages = QueryHelper.BuildCriteria(images.AsQueryable(), criteria);
                    return Json(filteredImages.ToDataSourceResult(request));
                }
                return Json(images.ToDataSourceResult(request));
            }
            return new JsonBadRequest(new { errors = ModelState.Errors() });
        }

        public async Task<IActionResult> GetImageSearchData(string property, string text, FilterType filterType, string requiredRelation = "", int parentId = 0)
        {
            var images = (await _imageViewModelService.CreateViewModelForList(parentId)).AsQueryable();
            if (property == "Tag")
            {
                var tags = images.SelectMany(i => i.Tags).ToList();

                if (text != null)
                {
                    tags = tags.Where(t => t.ToLower().Contains(text.ToLower().Replace("*", ""))).ToList();
                }
                var result = tags.OrderBy(t => t).Select(t => new { Tag = t }).Distinct().ToList();
                return Json(result);
            }
            else
            {
                images = QueryHelper.BuildCriteria(images, property, text, filterType, requiredRelation);
                var propertyExpression = ExpressionHelper.GetStringPropertyExpression<DocDocumentListViewModel>(property);
                var result = images.GroupBy(propertyExpression).Select(x => x.First()).OrderBy(property).ToList(); //distinct not working
                return Json(result);
            }
        }

    }
}