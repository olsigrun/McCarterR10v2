using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using IHostingEnvironment = Microsoft.AspNetCore.Hosting.IHostingEnvironment;

namespace R10.Web.Helpers
{
    public static class FileHelper
    {
        private static string AMSLogFolder => @"UserFiles\Searchable\Logs\AMS";
        private static string RMSLogFolder => @"UserFiles\Searchable\Logs\RMS";
        private static string FFLogFolder => @"UserFiles\Searchable\Logs\FF";
        private static string QuickEmailLogFolder => @"UserFiles\Searchable\Logs\QuickEmails";
        private static string QuickEmailAttachmentLogFolder => @"UserFiles\Searchable\Logs\QuickEmails";
        private static string DocMgtFolder => @"UserFiles\Searchable\Documents";
        private static string TemporaryFolder => @"UserFiles\Temporary Folder";

        public static string GetTemporaryFolder(this IHostingEnvironment hostingEnvironment, string userName)
        {
            var tempFolder = $"{TemporaryFolder}\\{userName}";
            return hostingEnvironment.GetFolder(tempFolder);
        }

        public static string GetAMSLogFolder(this IHostingEnvironment hostingEnvironment)
        {
            return hostingEnvironment.GetFolder(AMSLogFolder);
        }

        public static string GetRMSLogFolder(this IHostingEnvironment hostingEnvironment)
        {
            return hostingEnvironment.GetFolder(RMSLogFolder);
        }

        public static string GetFFLogFolder(this IHostingEnvironment hostingEnvironment)
        {
            return hostingEnvironment.GetFolder(FFLogFolder);
        }

        public static string GetQuickEmailLogFolder(this IHostingEnvironment hostingEnvironment, string system)
        {
            //return hostingEnvironment.GetFolder(Path.Combine(QuickEmailLogFolder, system));
            return hostingEnvironment.GetFolder(QuickEmailAttachmentLogFolder);
        }

        public static string GetQuickEmailLogPath(this IHostingEnvironment hostingEnvironment, string system, string fileName)
        {
            return Path.Combine(hostingEnvironment.GetQuickEmailLogFolder(system), Path.GetFileName(fileName));
        }

        public static string GetDocMgtPath(this IHostingEnvironment hostingEnvironment, string fileName)
        {
            return Path.Combine(hostingEnvironment.GetFolder(DocMgtFolder), Path.GetFileName(fileName));
        }


        public static string GetFolder(this IHostingEnvironment hostingEnvironment, string folderName)
        {
            var dir = new DirectoryInfo(Path.Combine(hostingEnvironment.ContentRootPath, folderName));
            if (!dir.Exists)
                dir.Create();

            return dir.FullName;
        }

        public static string AppendTimeStamp(this string fileName)
        {
            return string.Concat(
                Path.GetFileNameWithoutExtension(fileName),
                "_",
                DateTime.Now.ToString("yyyyMMddHHmmssfff"),
                Path.GetExtension(fileName)
                );
        }

        public static async Task<bool> SaveFileUpload(string filePath, IFormFile uploadedFile)
        {
            if (File.Exists(filePath))
                File.Delete(filePath);
            using (var fileStream = new FileStream(filePath, FileMode.Create))
            {
                await uploadedFile.CopyToAsync(fileStream);
            }
            return true;
        }

        public static bool DeleteFile(string filePath)
        {
            if (File.Exists(filePath))
            {
                try
                {
                    File.Delete(filePath);
                    return true;
                }
                catch
                {
                    return false;
                }
            }
            return true;
        }

        public static bool CreateAndSaveThumbnail (string imageFilePath, string thumbFilePath, int thumbWidth = 80, int thumbHeight = 80)
        {
            try
            {
                FileStream imageStream = new FileStream(imageFilePath, FileMode.Open, FileAccess.Read);
                Image image = Image.FromStream(imageStream);
                Image thumb = image.GetThumbnailImage(thumbWidth, thumbHeight, () => false, IntPtr.Zero);
                thumb.Save(thumbFilePath);

                imageStream.Dispose();
                image.Dispose();
                thumb.Dispose();

                return true;
            }
            catch (Exception e)
            {
                return false;
            }
        }
    }
}
