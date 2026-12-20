//
// Created by sanhuazhang on 2018/09/26
//

/*
 * Tencent is pleased to support the open source community by making
 * WCDB available.
 *
 * Copyright (C) 2017 THL A29 Limited, a Tencent company.
 * All rights reserved.
 *
 * Licensed under the BSD 3-Clause License (the "License"); you may not use
 * this file except in compliance with the License. You may obtain a copy of
 * the License at
 *
 *       https://opensource.org/licenses/BSD-3-Clause
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include "MasterItem.hpp"
#include "StringView.hpp"

namespace WCDB {

namespace Repair {

MasterItem::MasterItem() : rootpage(0)
{
}

bool MasterItem::isReservedTableName(const UnsafeStringView &tableName)
{
    return tableName.hasPrefix("sqlite_");
}

bool MasterItem::isVirtualTable(const UnsafeStringView &sql)
{
    //A virtual table is created by a "CREATE VIRTUAL TABLE" statement.
    //Its content is managed by the virtual table module, so it has no b-tree and
    //its root page in sqlite_master is always 0.
    const UnsafeStringView createVirtualTable("CREATE VIRTUAL TABLE");
    return sql.length() >= createVirtualTable.length()
           && sql.subStr(0, createVirtualTable.length())
              .caseInsensitiveEqual(createVirtualTable);
}

} //namespace Repair

} //namespace WCDB
