using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Entities
{
    public class QECustomField : QECustomFieldDetail
    {
        public QEDataSource? QEDataSource { get; set; }
    }

    public class QECustomFieldDetail : BaseEntity
    {
        [Key]
        public int CFId { get; set; }
        public int DataSourceID { get; set; }
        public string? FieldName { get; set; }
        public string? Condition { get; set; }
        public int Value { get; set; }
        public string? Period { get; set; }
        [Display(Name = "Custom Merged Field Name")]
        public string? CustomFieldName { get; set; }

    }
}
