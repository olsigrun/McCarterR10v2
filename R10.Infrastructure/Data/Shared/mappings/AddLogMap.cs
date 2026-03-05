using System;
using System.Collections.Generic;
using System.Text;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities;
using R10.Core.Entities;

namespace R10.Infrastructure.Data.Shared.mappings
{
    public class AddLogMap : IEntityTypeConfiguration<AddLog>
    {
        public void Configure(EntityTypeBuilder<AddLog> builder)
        {
            builder.ToTable("tblAddLog");
            builder.HasKey(d => d.AddLogId);            
        }
    }
}
