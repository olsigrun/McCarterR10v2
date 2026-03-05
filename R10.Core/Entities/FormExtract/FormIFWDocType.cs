using R10.Core.Entities.Patent;
using System.ComponentModel.DataAnnotations;

namespace R10.Core.Entities.FormExtract
{
    public class FormIFWDocType
    {
        [Key]
        public int DocTypeId { get; set; }
        
        public int FormTypeId { get; set; }
        public string DocDesc { get; set; }
        public string ModelId { get; set; }
        public string ScanPages { get; set; }

        public bool IsEnabled { get; set; }

        public FormIFWFormType FormIFWFormType { get; set; }
        public List<FormIFWActMap> FormIFWActMaps { get; set; }
        public List<RTSSearchUSIFW> RTSSearchUSIFWs { get; set; }
        
    }
}
