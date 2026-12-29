/// A pasta, ao lado do arquivo [path], das cópias com o nome sugerido. Ela é
/// apagada junto com o arquivo.
String namedCopiesPath(String path) => '$path$namedCopiesSuffix';

const namedCopiesSuffix = '.share';
