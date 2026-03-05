using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Net.Http.Headers;
using Newtonsoft.Json;
using R9.Core.DTOs;
using R9.Core.Entities;
using R9.Core.Entities.Shared;
using R9.Core.Helpers;
using R9.Core.Interfaces;
using R9.Web.Areas.Shared.ViewModels;
using R9.Web.Extensions.ActionResults;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Models;
using R9.Web.Security;
using System;
using System.Collections.Generic;
using System.IO;
using System.Net.Mail;
using System.Net.Mime;
using System.Threading.Tasks;

namespace R9.Web.Areas.GeneralMatter.Controllers
{
    [Area("GeneralMatter"), Authorize(Policy = GeneralMatterAuthorizationPolicy.CanAccessSystem)]
    public class MatterQuickEmailController : QuickEmailControllerzz
    {
        private readonly IAuthorizationService _authService;
        private readonly IEmailSender _emailSender;
        private readonly IHostingEnvironment _hostingEnvironment;

        private const string System = "GeneralMatter";
        private const string SystemType = "G";
        private const string QuickEmailFolder = @"UserFiles\QuickEmails";
        private const string ImagesFolder = @"UserFiles\Images";

        public MatterQuickEmailController(IAuthorizationService authService, IEmailSender emailSender, IOuickEmailViewModelService quickEmailViewModelService,
            IQuickEmailService quickEmailService, IHostingEnvironment hostingEnvironment, IMapper mapper) : 
            base(quickEmailViewModelService, quickEmailService, mapper)
        {
            _authService = authService;
            _emailSender = emailSender;
            _hostingEnvironment = hostingEnvironment;
        }

        public async Task<IActionResult> Email(string screenCode, ScreenName parentScreenName, string parentKey, int parentId, string parentTable, bool includeImages)
        {
            var parameter = new QuickEmailParameterViewModel { SystemType = SystemType, ScreenCode = screenCode, ParentScreenName = parentScreenName, ParentKey = parentKey, ParentId = parentId, ParentTable = parentTable, IncludeImages = includeImages };
            var viewModel = await GetDefaultOrFirstQuickEmail(parameter);
            if (viewModel == null)
                return new NoRecordFoundResult(); 
            else
                return PartialView($"Views/QuickEmail/_QuickEmail.cshtml", viewModel);
        }
        
        public async Task<IActionResult> GetQuickEmail(int qeSetupId, string parentKey, int parentId, string parentTable, string screenName)
        {
            var viewModel = await GetDetails(qeSetupId, parentKey, parentId, parentTable, SystemType, screenName);
            return Json(viewModel);
        }

        [HttpPost]
        public async Task<IActionResult> SendEmail(QuickEmailDetailViewModel viewModel)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }
            
            _emailSender.From = new MailAddress(viewModel.FromAddress);
            _emailSender.To = GetAddresses(viewModel.To);
            _emailSender.Cc = GetAddresses(viewModel.CopyTo);
            _emailSender.Bcc = GetAddresses(viewModel.Bcc);
            _emailSender.ReplyTo = GetAddresses(viewModel.ReplyToAddress);
            await AttachImages(viewModel.Images);
            await AttachFiles(viewModel.Files);

            var result = await _emailSender.SendEmailAsync(viewModel.Subject, viewModel.Body);

            if (result.Success)
                await LogEmail(viewModel);

            // delete selected images and uploaded files in users Temporary folder
            DeleteAttachedFiles();

            return Json(result);
        }

        public async Task<int> LogEmail(QuickEmailDetailViewModel viewModel)
        {
            var qeLog = new QELog
            {
                SystemType = viewModel.SystemType,
                QESetupId = viewModel.QESetupID,
                TemplateName = await GetTemplateName(viewModel.QESetupID),
                ScreenId = viewModel.ScreenId,
                DataKey = viewModel.ParentKey,
                DataKeyValue = viewModel.ParentId,
                To = viewModel.To,
                Cc = viewModel.CopyTo,
                From = viewModel.FromAddress,
                ReplyTo = viewModel.ReplyToAddress,
                Bcc = viewModel.Bcc,
                Subject = viewModel.Subject,
                Body = viewModel.Body,
                Attachments = await GetAttachments(viewModel, System),
                GenBy = User.GetUserName(),
                GenDate = DateTime.Now
        };

            await _service.AddLogAsync(qeLog);
            return qeLog.LogID;
        }

        public async Task<IActionResult> RecipientRead([DataSourceRequest] DataSourceRequest request, int qeSetupId, int parentId, string parentTable )
        {
            var result = (await GetRecipients(qeSetupId, parentId, parentTable)).ToDataSourceResult(request);
            return Json(result);
        }
        public async Task<IActionResult> ImageRead([DataSourceRequest] DataSourceRequest request, int dataSourceId, int parentId)
        {
            var imagesPath = Path.Combine(_hostingEnvironment.ContentRootPath, ImagesFolder, System);

            // get images that exist in the server
            var result = (await GetExistImages(dataSourceId, parentId, imagesPath)).ToDataSourceResult(request);
            return Json(result);
        }

        private async Task AttachImages(string json)
        {
            if (string.IsNullOrEmpty(json))
                return;

            var images = JsonConvert.DeserializeObject<List<AttachedFileDTO>>(json);

            foreach (var image in images)
            {
                var imageTitle = image.FileTitle;   // koala
                var imagePath = image.FileName;     // 123.jpg
                var extension = Path.GetExtension(imagePath);
                var sourceFile = ImageHelper.GetPhysicalFilePath(System, imagePath, ImageHelper.CPiSavedFileType.Image);
                var destFile = GetTemporaryFolder(imageTitle + extension);

                // Copy file from Images directory to User's temporary folder directory
                await ImageHelper.CopyFileAsync(sourceFile, destFile);

                // Add the file attachment to this email message.
                AttachFile(destFile);
            }
        }

        private async Task AttachFiles(IEnumerable<IFormFile> files)
        {
            if (files == null)
                return;

            foreach (var file in files)
            {
                var fileContent = ContentDispositionHeaderValue.Parse(file.ContentDisposition);
                var fileName = GetValidFileName(fileContent.FileName.ToString());
                var fullPath = GetTemporaryFolder(fileName);

                // Save uploaded file to User's temporary folder directory
                await ImageHelper.SaveFile(file, fullPath);

                // Add the file attachment to this email message.
                AttachFile(fullPath);
            }
        }

        private void AttachFile(string file)
        {
            // Create the file attachment for this email message.
            Attachment data = new Attachment(file, MediaTypeNames.Application.Octet);

            // Add time stamp information for the file.
            ContentDisposition disposition = data.ContentDisposition;
            disposition.CreationDate = global::System.IO.File.GetCreationTime(file);
            disposition.ModificationDate = global::System.IO.File.GetLastWriteTime(file);
            disposition.ReadDate = global::System.IO.File.GetLastAccessTime(file);

            // Add the file attachment to this email message.
            _emailSender.Attachments.Add(data);
        }
        

    }
}