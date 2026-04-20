// 作业票 8 类作业的字段配置、API 前缀、详情页 6 步定义。
// 与 flet `pages/ticket/config.py` 1:1 对齐,不增删字段。

enum FieldWidget {
  input,
  selectSingle,
  selectMulti,
  datetime,
  radio,
  number,
}

class FieldOption {
  const FieldOption(this.text, this.value);
  final String text;
  final String value;
}

class FieldDef {
  const FieldDef({
    required this.key,
    required this.label,
    required this.widget,
    this.required = true,
    this.source = '',
    this.conditionKey,
    this.conditionValue,
    this.radioOptions = const [],
  });

  final String key;
  final String label;
  final FieldWidget widget;
  final bool required;

  /// select_single / select_multi 的数据源键名(departs / peoples / cameras / ...)
  final String source;

  /// 条件显示 —— 依赖字段 key 及匹配值
  final String? conditionKey;
  final String? conditionValue;

  /// radio 选项
  final List<FieldOption> radioOptions;
}

// 是/否 选项
const List<FieldOption> _yesNo = [
  FieldOption('否', '0'),
  FieldOption('是', '1'),
];

// ============================================================
// 公共字段
// ============================================================

const List<FieldDef> commonFields = [
  FieldDef(
    key: 'sqdw',
    label: '申请单位',
    widget: FieldWidget.selectSingle,
    source: 'departs',
  ),
  FieldDef(
    key: 'sqr',
    label: '申请人',
    widget: FieldWidget.selectSingle,
    source: 'peoples',
  ),
  FieldDef(
    key: 'cameraId',
    label: '摄像头',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'cameras',
  ),
];

const List<FieldDef> commonTailFields = [
  FieldDef(
    key: 'sjdqttszy',
    label: '涉及的其他特殊作业',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'typeList',
  ),
  FieldDef(
    key: 'sjdqttszyaqzyzbh',
    label: '涉及的其他特殊作业证编号',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'qttsywbhs',
  ),
  FieldDef(
    key: 'qtaqcsbzr',
    label: '其他安全措施编制人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'aqjdr',
    label: '安全交底人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'jsjdr',
    label: '接受交底人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> dhTailFields = [
  FieldDef(
    key: 'sjdqttszy',
    label: '涉及的其他特殊作业',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'typeList',
  ),
  FieldDef(
    key: 'qttsywbh',
    label: '涉及的其他特殊作业证编号',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'qttsywbhs',
  ),
  FieldDef(
    key: 'qtaqcsbzr',
    label: '其他安全措施编制人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'aqjdr',
    label: '安全交底人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'jsjdr',
    label: '接受交底人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> commonEndFields = [
  FieldDef(
    key: 'szdw',
    label: '所在单位负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'ysr',
    label: '验收人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

// ============================================================
// 各类型特有字段
// ============================================================

const List<FieldDef> dhFields = [
  FieldDef(key: 'beginTime', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'endTime', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydd', label: '动火地点及动火部位', widget: FieldWidget.input),
  FieldDef(key: 'zynr', label: '作业内容', widget: FieldWidget.input),
  FieldDef(
    key: 'zyjb',
    label: '动火作业级别',
    widget: FieldWidget.selectSingle,
    source: 'zyjbs',
  ),
  FieldDef(key: 'zyfs', label: '动火方式', widget: FieldWidget.input),
  FieldDef(key: 'sgdw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(
    key: 'zyr',
    label: '作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoplesZS',
  ),
  FieldDef(
    key: 'dhzsbh',
    label: '动火人证书编号',
    widget: FieldWidget.selectMulti,
    source: 'peoplesZSs',
  ),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'jhrzsbh',
    label: '监护人证书编号',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'sfxyaqjc',
    label: '是否需要动火分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'aqjcr',
    label: '动火分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxyaqjc',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'aqglbm',
    label: '安全管理部门人员',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyspr',
    label: '动火审批人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'dhqgwdbbcyp',
    label: '动火前岗位当班班长验票',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

/// 动火详情页额外只读字段(不在新增表单里出现)
const List<FieldDef> dhDetailExtraFields = [
  FieldDef(
    key: 'createTime',
    label: '作业申请时间',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'zyzbh',
    label: '作业证编号',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'whbs',
    label: '风险辨识结果',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'startTime',
    label: '动火作业实施开始时间',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'dhEndTime',
    label: '动火作业实施结束时间',
    widget: FieldWidget.input,
    required: false,
  ),
  FieldDef(
    key: 'time',
    label: '作业时间(s)',
    widget: FieldWidget.input,
    required: false,
  ),
];

const List<FieldDef> sxkjFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'sxkjssdw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(key: 'zydd', label: '作业地点', widget: FieldWidget.input),
  FieldDef(key: 'zynr', label: '作业内容', widget: FieldWidget.input),
  FieldDef(key: 'sxkjmc', label: '受限空间名称', widget: FieldWidget.input),
  FieldDef(
    key: 'sxkjnyyjzmc',
    label: '受限空间内原有介质名称',
    widget: FieldWidget.input,
  ),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyr',
    label: '作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'sfxysxkjfx',
    label: '是否需要受限空间分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'sxkjfxr',
    label: '受限空间分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxysxkjfx',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'shbmfzr',
    label: '审核部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> gcFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydd', label: '作业地点', widget: FieldWidget.input),
  FieldDef(key: 'zynr', label: '作业内容', widget: FieldWidget.input),
  FieldDef(key: 'zygd', label: '作业高度(米)', widget: FieldWidget.number),
  FieldDef(
    key: 'zyjb',
    label: '作业级别',
    widget: FieldWidget.selectSingle,
    source: 'zyjbs',
  ),
  FieldDef(key: 'zydw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyr',
    label: '作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'shbmfzr',
    label: '审核部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> dzFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'dzdd', label: '吊装地点', widget: FieldWidget.input),
  FieldDef(key: 'dzgjmc', label: '吊具名称', widget: FieldWidget.input),
  FieldDef(key: 'dznr', label: '吊物内容', widget: FieldWidget.input),
  FieldDef(
    key: 'zyr',
    label: '吊装作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'ssr',
    label: '司索人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(key: 'qdzwzl', label: '吊物质量(t)', widget: FieldWidget.number),
  FieldDef(
    key: 'zyjb',
    label: '作业级别',
    widget: FieldWidget.selectSingle,
    source: 'zyjbs',
  ),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyzh',
    label: '作业指挥',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'shbmfzr',
    label: '审核部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> lsydFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydd', label: '作业地点', widget: FieldWidget.input),
  FieldDef(key: 'zynr', label: '作业内容', widget: FieldWidget.input),
  FieldDef(
    key: 'dyjrdjxkydgl',
    label: '电源接入点及许可用电功率',
    widget: FieldWidget.input,
  ),
  FieldDef(key: 'gzdy', label: '工作电压', widget: FieldWidget.input),
  FieldDef(
    key: 'ydsbmcjedgl',
    label: '用电设备名称及额定功率',
    widget: FieldWidget.input,
  ),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'ydr',
    label: '用电人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyr',
    label: '作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'dgzh',
    label: '电工证号',
    widget: FieldWidget.selectMulti,
    required: false,
    source: 'peoplesZSs',
  ),
  FieldDef(
    key: 'sfxylsydfx',
    label: '是否需要临时用电分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'lsydfxr',
    label: '临时用电分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxylsydfx',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'yddwfzr',
    label: '用电单位负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'psddwfzr',
    label: '配送电单位负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> mbcdFields = [
  FieldDef(key: 'zysskssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(
    key: 'zylx',
    label: '作业类别',
    widget: FieldWidget.selectSingle,
    source: 'zylxs',
  ),
  FieldDef(key: 'zydd', label: '作业地点', widget: FieldWidget.input),
  FieldDef(key: 'sbgdmc', label: '设备、管道名称', widget: FieldWidget.input),
  FieldDef(key: 'jz', label: '介质', widget: FieldWidget.input),
  FieldDef(key: 'wd', label: '温度', widget: FieldWidget.input),
  FieldDef(key: 'yl', label: '压力', widget: FieldWidget.input),
  FieldDef(key: 'mbcz', label: '盲板-材质', widget: FieldWidget.input),
  FieldDef(key: 'mbgg', label: '盲板-规格', widget: FieldWidget.input),
  FieldDef(key: 'mbbh', label: '盲板-编号', widget: FieldWidget.input),
  FieldDef(
    key: 'mbwztbzr',
    label: '盲板位置图编制人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(key: 'mbbzsj', label: '盲板编制时间', widget: FieldWidget.datetime),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'zyr',
    label: '作业人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'sfxymbcdfx',
    label: '是否需要盲板抽堵分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'mbcdfxr',
    label: '盲板抽堵分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxymbcdfx',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> dlFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(key: 'sjxgdw', label: '涉及相关单位(部门)', widget: FieldWidget.input),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(key: 'dldd', label: '断路地点', widget: FieldWidget.input),
  FieldDef(key: 'dlyy', label: '断路原因', widget: FieldWidget.input),
  FieldDef(
    key: 'sfxydlfx',
    label: '是否需要断路分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'dlfxr',
    label: '断路分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxydlfx',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zydwfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'xfaqglbmfzr',
    label: '消防、安全管理部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

const List<FieldDef> dtFields = [
  FieldDef(key: 'zysqsj', label: '申请时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyshkssj', label: '作业开始时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zyssjssj', label: '作业结束时间', widget: FieldWidget.datetime),
  FieldDef(key: 'zydw', label: '作业单位', widget: FieldWidget.input),
  FieldDef(key: 'zydd', label: '作业地点', widget: FieldWidget.input),
  FieldDef(key: 'zynr', label: '作业内容', widget: FieldWidget.input),
  FieldDef(
    key: 'jhr',
    label: '监护人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'sfxydtfx',
    label: '是否需要动土分析',
    widget: FieldWidget.radio,
    radioOptions: _yesNo,
  ),
  FieldDef(
    key: 'dtfxr',
    label: '动土分析人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
    conditionKey: 'sfxydtfx',
    conditionValue: '1',
  ),
  FieldDef(
    key: 'zyfzr',
    label: '作业负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'sdqgysbxfaqbmfzrhq',
    label: '有关部门负责人会签确认',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
  FieldDef(
    key: 'spbmfzr',
    label: '审批部门负责人',
    widget: FieldWidget.selectMulti,
    source: 'peoples',
  ),
];

// ============================================================
// 类型配置
// ============================================================

class TicketTypeConfig {
  const TicketTypeConfig({
    required this.code,
    required this.name,
    required this.typeValue,
    required this.extraFields,
    required this.apiPrefix,
    required this.addPath,
    required this.editPath,
    required this.queryPath,
    required this.coordField,
    this.analysisDefault = '0',
    this.analysisTitle = '',
    this.zyjbDict = '',
    this.tailFields = commonTailFields,
  });

  final String code;
  final String name;
  final String typeValue;
  final List<FieldDef> extraFields;
  final String apiPrefix;
  final String addPath;
  final String editPath;
  final String queryPath;
  final String coordField;
  final String analysisDefault;
  final String analysisTitle;
  final String zyjbDict;
  final List<FieldDef> tailFields;
}

const Map<String, TicketTypeConfig> ticketTypes = {
  'DH': TicketTypeConfig(
    code: 'DH',
    name: '动火作业',
    typeValue: '3',
    extraFields: dhFields,
    apiPrefix: '/jeecg-boot/app/ticket',
    addPath: '/jeecg-boot/ticket/application/tbTicketApplication/addAPP',
    editPath: '/jeecg-boot/ticket/application/tbTicketApplication/edit',
    queryPath: '/jeecg-boot/app/ticket/queryPageById',
    coordField: 'zb',
    analysisDefault: '1',
    analysisTitle: '动火分析',
    zyjbDict: 'tb_zyp_dh_type',
    tailFields: dhTailFields,
  ),
  'SXKJ': TicketTypeConfig(
    code: 'SXKJ',
    name: '受限空间作业',
    typeValue: '4',
    extraFields: sxkjFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/sxkj',
    addPath: '/jeecg-boot/ticketprocess/sxkj/tbTicketSXKJApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/sxkj/tbTicketSXKJApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/sxkj/queryPageById',
    coordField: 'zyzb',
    analysisDefault: '1',
    analysisTitle: '受限空间分析',
  ),
  'GC': TicketTypeConfig(
    code: 'GC',
    name: '高处作业',
    typeValue: '5',
    extraFields: gcFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/gc',
    addPath: '/jeecg-boot/ticketprocess/gc/tbTicketGCApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/gc/tbTicketGCApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/gc/queryPageById',
    coordField: 'zyzb',
    analysisTitle: '高处分析',
    zyjbDict: 'tb_zyp_gc_type',
  ),
  'DZ': TicketTypeConfig(
    code: 'DZ',
    name: '吊装作业',
    typeValue: '7',
    extraFields: dzFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/dz',
    addPath: '/jeecg-boot/ticketprocess/dz/tbTicketDZApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/dz/tbTicketDZApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/dz/queryPageById',
    coordField: 'dzzb',
    analysisTitle: '吊装分析',
    zyjbDict: 'tb_zyp_dz_type',
  ),
  'LSYD': TicketTypeConfig(
    code: 'LSYD',
    name: '临时用电作业',
    typeValue: '8',
    extraFields: lsydFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/lsyd',
    addPath:
        '/jeecg-boot/ticketprocess/lsyd/tbTicketApplicationLsydaq/addAPP',
    editPath:
        '/jeecg-boot/ticketprocess/lsyd/tbTicketApplicationLsydaq/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/lsyd/queryPageById',
    coordField: 'zyzb',
    analysisDefault: '1',
    analysisTitle: '临时用电分析',
  ),
  'MBCD': TicketTypeConfig(
    code: 'MBCD',
    name: '盲板抽堵作业',
    typeValue: '10',
    extraFields: mbcdFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/mbcd',
    addPath: '/jeecg-boot/ticketprocess/mbcd/tbTicketMBCDApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/mbcd/tbTicketMBCDApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/mbcd/queryPageById',
    coordField: 'zb',
    analysisTitle: '盲板抽堵分析',
  ),
  'DL': TicketTypeConfig(
    code: 'DL',
    name: '断路作业',
    typeValue: '11',
    extraFields: dlFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/dl',
    addPath: '/jeecg-boot/ticketprocess/dl/tbTicketDLApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/dl/tbTicketDLApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/dl/queryPageById',
    coordField: 'dlzb',
    analysisTitle: '断路分析',
  ),
  'DT': TicketTypeConfig(
    code: 'DT',
    name: '动土作业',
    typeValue: '12',
    extraFields: dtFields,
    apiPrefix: '/jeecg-boot/app/ticketprocess/dt',
    addPath: '/jeecg-boot/ticketprocess/dt/tbTicketDTApplication/addAPP',
    editPath: '/jeecg-boot/ticketprocess/dt/tbTicketDTApplication/edit',
    queryPath: '/jeecg-boot/app/ticketprocess/dt/queryPageById',
    coordField: 'zyzb',
    analysisTitle: '动土分析',
  ),
};

TicketTypeConfig? getConfigByTypeValue(String typeValue) {
  for (final c in ticketTypes.values) {
    if (c.typeValue == typeValue) return c;
  }
  return null;
}

List<FieldDef> getAllFields(TicketTypeConfig config) {
  final tail = config.tailFields;
  return [...commonFields, ...config.extraFields, ...tail, ...commonEndFields];
}

List<FieldDef> getDetailDisplayFields(TicketTypeConfig config) {
  final base = getAllFields(config);
  if (config.code != 'DH') return base;

  final pool = <String, FieldDef>{
    for (final f in [...base, ...dhDetailExtraFields]) f.key: f,
  };

  FieldDef pop(String key, [String? label]) {
    final f = pool.remove(key);
    if (f != null) return f;
    return FieldDef(
      key: key,
      label: label ?? key,
      widget: FieldWidget.input,
      required: false,
    );
  }

  final ordered = <FieldDef>[
    pop('sqdw', '申请单位'),
    pop('sqr', '申请人'),
    pop('createTime', '作业申请时间'),
    pop('zyzbh', '作业证编号'),
    pop('zyjb', '作业级别'),
    pop('zynr', '作业内容'),
    pop('zydd', '动火地点及动火部位'),
    pop('zyfs', '动火方式'),
    pop('zyr', '动火人'),
    pop('dhzsbh', '动火人证书编号'),
    pop('sgdw', '作业单位'),
    pop('zyfzr', '作业负责人'),
    pop('sjdqttszy', '关联的其他特殊作业'),
    pop('whbs', '风险辨识结果'),
    pop('startTime', '动火作业实施开始时间'),
    pop('dhEndTime', '动火作业实施结束时间'),
    pop('time', '作业时间(s)'),
    pop('sfxyaqjc', '是否需要动火分析'),
    pop('aqjcr', '动火分析人'),
    pop('qtaqcsbzr', '其他安全措施编制人'),
    pop('aqjdr', '安全交底人'),
    pop('jsjdr', '接受交底人'),
    pop('jhr', '监护人'),
    pop('jhrzsbh', '监护人证书编号'),
    pop('szdw', '所在单位负责人'),
    pop('aqglbm', '安全管理部门'),
    pop('zyspr', '动火审批人'),
    pop('dhqgwdbbcyp', '动火前,岗位顶班班长验票'),
    pop('ysr', '验收人'),
  ];

  const exclude = {
    'cameraId',
    'beginTime',
    'endTime',
    'sjdqttszyaqzyzbh',
    'qttsywbh',
  };
  for (final entry in pool.entries) {
    if (!exclude.contains(entry.key)) ordered.add(entry.value);
  }
  return ordered;
}

class DetailStep {
  const DetailStep(this.label, this.icon);
  final String label;
  final String icon;
}

const List<DetailStep> detailSteps = [
  DetailStep('基本信息', 'info'),
  DetailStep('安全分析', 'detection'),
  DetailStep('安全评估', 'assessment'),
  DetailStep('安全交底', 'clarification'),
  DetailStep('作业审批', 'approval'),
  DetailStep('作业验收', 'acceptance'),
];

/// 后端类型值 → 中文简称
const Map<String, String> typeValueNames = {
  '3': '动火作业',
  '4': '受限空间作业',
  '5': '高处作业',
  '7': '吊装作业',
  '8': '临时用电作业',
  '10': '盲板抽堵作业',
  '11': '断路作业',
  '12': '动土作业',
};
