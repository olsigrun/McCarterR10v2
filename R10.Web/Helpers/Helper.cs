using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading.Tasks;
using System.Xml;
using System.Xml.Linq;
using System.Xml.XPath;
using System.Xml.Xsl;
using iText.Forms;
using iText.Forms.Fields;
using iText.Forms.Xfa;
using iText.Kernel.Pdf;
using R10.Web.Interfaces;

namespace R10.Web.Helpers
{
    public static class Helper
    {
        public static string BuildSortableLink(string column, string label)
        {
            var link = $"<span class='k-link' data-field='{column}' data-label='{label}'><a href='#' class='k-link'>{label}</a></span>";
            return link;
        }

        public static void ExtractPdfPage(Stream sourcePdf, int[] pageNumbersToExtract, string outPdf)
        {
            try
            {
                var reader = new iTextSharp.text.pdf.PdfReader(sourcePdf);
                var doc = new iTextSharp.text.Document(reader.GetPageSizeWithRotation(1));

                using (var outputStream = new FileStream(outPdf, FileMode.Create)) {
                    var pdfCopy = new iTextSharp.text.pdf.PdfCopy(doc, outputStream);
                    doc.Open();
                    foreach (int pageNum in pageNumbersToExtract)
                    {
                        var page = pdfCopy.GetImportedPage(reader, pageNum);
                        pdfCopy.AddPage(page);
                    }
                    doc.Close();
                    reader.Close();
                    pdfCopy.Close();
                }
            }
            catch (Exception ex)
            {
            }
        }

        public static int ExtractPdfPageCount(Stream sourcePdf)
        {
            try
            {
                var reader = new iTextSharp.text.pdf.PdfReader(sourcePdf);
                sourcePdf.Position = 0;
                return reader.NumberOfPages;
            }
            catch (Exception ex)
            {
                return 0;
            }
        }
    }


}
